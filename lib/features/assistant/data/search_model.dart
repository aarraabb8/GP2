import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Finds the knowledge records that answer a question, on the device.
///
/// The word vectors were trained for JordanSide (ai/training/README.md) and
/// are joined with a keyword score. Works without a connection. The text
/// steps are a port of ai/training/text.py and train_retriever.py: change
/// both together, `test/assistant_test.dart` compares them.
class SearchModel {
  SearchModel._(this._scores, this._index, this._longest, this._owner, this.ids, this._postings, this._keywordWeight, this._dim, this._tokens, this._scale, this._passages);

  final List<double> _scores;
  final Map<String, int> _index;
  final int _longest, _dim;
  final List<int> _owner;
  final List<String> ids;
  final Map<String, List<dynamic>> _postings;
  final double _keywordWeight;
  final Int8List _tokens, _passages;
  final Float32List _scale;

  static SearchModel read(ByteData file) {
    final size = file.getUint32(0, Endian.little), base = file.offsetInBytes;
    final head = jsonDecode(utf8.decode(file.buffer.asUint8List(base + 4, size))) as Map<String, dynamic>;
    final tokens = (head['tokens'] as List).cast<String>(), dim = head['dim'] as int, owner = (head['owner'] as List).cast<int>();
    var at = 4 + size;
    final vectors = file.buffer.asInt8List(base + at, tokens.length * dim);
    at += vectors.length + (-vectors.length % 4);
    final scale = Float32List(tokens.length);
    for (var i = 0; i < scale.length; i++) {
      scale[i] = file.getFloat32(at + 4 * i, Endian.little);
    }
    at += 4 * scale.length;
    return SearchModel._(
      [for (final s in head['scores'] as List) (s as num).toDouble()],
      {for (var i = 0; i < tokens.length; i++) tokens[i]: i},
      tokens.fold(0, (m, t) => math.max(m, t.length)),
      owner,
      (head['ids'] as List).cast<String>(),
      (head['postings'] as Map).map((k, v) => MapEntry(k as String, v as List)),
      (head['keyword_weight'] as num).toDouble(),
      dim,
      vectors,
      scale,
      file.buffer.asInt8List(base + at, owner.length * dim),
    );
  }

  static const _letters = {'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ئ': 'ي', 'ؤ': 'و', 'ة': 'ه', 'گ': 'ك', 'چ': 'ج', 'ک': 'ك', 'ی': 'ي'};
  static const _accents = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ', _plain = 'aaaaaaceeeeiiiinooooouuuuyy';
  static final _marks = RegExp('[\u064b-\u065f\u0670\u0640\u200c-\u200f]');
  static final _other = RegExp('[^a-z0-9\u0621-\u064a]+');

  /// Lower case, one spelling for alef, yaa and taa marbuta, plain digits.
  static String normalise(String text) {
    final out = StringBuffer();
    for (final c in text.toLowerCase().replaceAll(_marks, '').split('')) {
      final code = c.codeUnitAt(0), accent = _accents.indexOf(c);
      out.write(_letters[c] ?? (accent >= 0 ? _plain[accent] : (code >= 0x660 && code <= 0x669 ? '${code - 0x660}' : c)));
    }
    return out.toString().replaceAll("'", '').replaceAll('\u2019', '').replaceAll(_other, ' ').trim();
  }

  List<int> _word(String word) {
    final w = '_$word', n = w.length;
    final best = List.filled(n + 1, -1e9), back = List.filled(n + 1, 0);
    best[0] = 0;
    for (var i = 0; i < n; i++) {
      if (best[i] <= -1e8) continue;
      for (var j = i + 1; j <= math.min(n, i + _longest); j++) {
        final k = _index[w.substring(i, j)];
        if (k != null && best[i] + _scores[k] > best[j]) {
          best[j] = best[i] + _scores[k];
          back[j] = i;
        }
      }
      if (best[i] - 30 > best[i + 1]) {
        best[i + 1] = best[i] - 30;
        back[i + 1] = i;
      }
    }
    final out = <int>[];
    for (var j = n; j > 0; j = back[j]) {
      final k = _index[w.substring(back[j], j)];
      if (k != null) out.add(k);
    }
    return out.reversed.toList();
  }

  List<int> tokenise(String text) {
    final all = [for (final w in normalise(text).split(' ')) if (w.isNotEmpty) ..._word(w)];
    return all.length > 128 ? all.sublist(0, 128) : all;
  }

  static final _stop = {
    ...'the a an of to in on for and or is are i my me we can do how what where with at it from that this which any some near in by be you'.split(' '),
    ...'في من على الي عن مع شو وين كيف هل انا بدي بدنا ممكن او و يا هو هي هذا هاد هاي اشي كل لو'.split(' '),
  };
  static final _arabic = RegExp('[\u0621-\u064a]');

  /// Content words with the common prefixes and endings taken off.
  static List<String> stems(String text) {
    final out = <String>[];
    for (var w in normalise(text).split(' ')) {
      if (w.isEmpty || _stop.contains(w)) continue;
      final ar = _arabic.hasMatch(w);
      if (ar) {
        for (final p in const ['وال', 'بال', 'عال', 'لل', 'ال', 'ب', 'ع', 'و', 'ل']) {
          if (w.startsWith(p) && w.length - p.length >= 3) {
            w = w.substring(p.length);
            break;
          }
        }
      }
      for (final p in ar ? const ['ات', 'ين', 'ه', 'ي'] : const ['ing', 'es', 's', 'ed']) {
        if (w.endsWith(p) && w.length - p.length >= 3) {
          w = w.substring(0, w.length - p.length);
          break;
        }
      }
      out.add(w);
    }
    return out;
  }

  /// Record ids with their score, best first.
  List<(String, double)> search(String question) {
    final n = ids.length, score = List.filled(n, -1.0);
    final v = List.filled(_dim, 0.0);
    for (final t in tokenise(question)) {
      final s = _scale[t], at = t * _dim;
      for (var d = 0; d < _dim; d++) {
        v[d] += _tokens[at + d] * s;
      }
    }
    final length = math.sqrt(v.fold(0.0, (a, x) => a + x * x)) + 1e-9;
    for (var p = 0; p < _owner.length; p++) {
      var dot = 0.0;
      final at = p * _dim;
      for (var d = 0; d < _dim; d++) {
        dot += _passages[at + d] * v[d];
      }
      dot /= length * 127;
      if (dot > score[_owner[p]]) score[_owner[p]] = dot;
    }
    final words = List.filled(n, 0.0);
    for (final w in stems(question).toSet()) {
      final p = _postings[w];
      if (p == null) continue;
      for (var i = 0; i < p.length; i += 2) {
        words[p[i] as int] += (p[i + 1] as num).toDouble();
      }
    }
    final out = [for (var i = 0; i < n; i++) (ids[i], score[i] + _keywordWeight * words[i] / (words[i] + 8))];
    return out..sort((a, b) => b.$2.compareTo(a.$2));
  }
}
