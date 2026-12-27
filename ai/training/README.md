# Search model
1. `prepare_base.py` downloads the base model and keeps the Arabic and English tokens.
2. `train_retriever.py` compares settings on the development questions (`experiments.json`).
3. `export_model.py` trains the chosen settings and writes `assets/ai/search_model.bin` and `test/fixtures/search_parity.json`.

`text.py` cuts text into tokens. `lib/features/assistant/data/search_model.dart` is the same code in Dart: change both together.
Needs Python with torch, numpy, model2vec and, for the comparison only, sentence-transformers.
