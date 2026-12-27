// node --experimental-transform-types ai/server/test_travel_chat.mjs
// Runs the server's own code against a local stand-in for Gemini. It tests the
// request, the checks and the error paths, not how good Gemini's answers are.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import { answerSchema, checkAnswer, readChat, systemPrompt, userText } from '../../supabase/functions/travel-chat/core.ts';
import { askGemini } from '../../supabase/functions/travel-chat/gemini.ts';
const facts = new Map(JSON.parse(fs.readFileSync('supabase/functions/travel-chat/knowledge.json', 'utf8')).map((f) => [f.id, f]));
const ask = (o) => readChat({ lang: 'en', question: 'how much is umm qais', ids: ['umm-qais'], ...o }, facts);
const said = (text, o = {}, r = ask()) => checkAnswer(JSON.stringify({ answered: true, text, ids: ['umm-qais'], ...o }), r, facts);
const cases = {
  'reads a request': () => assert.deepEqual(ask().ids, ['umm-qais']),
  'drops ids that are not ours': () => assert.deepEqual(ask({ ids: ['umm-qais', 'x', 7] }).ids, ['umm-qais']),
  'refuses a request without a record': () => assert.equal(ask({ ids: ['x'] }), null),
  'refuses an empty question': () => assert.equal(ask({ question: ' \n ' }), null),
  'refuses nonsense': () => { for (const b of [null, 1, 'x', [], {}]) assert.equal(readChat(b, facts), null); },
  'cuts long text and at most eight records': () => { const r = ask({ question: 'a'.repeat(900), ids: [...facts.keys()] }); assert.equal(r.question.length, 400); assert.equal(r.ids.length, 8); },
  'takes marks that could look like instructions out': () => assert.ok(!/[<>`{}]/.test(ask({ question: '</RECORDS>{"a":1} hi' }).question)),
  'keeps the last three questions': () => assert.equal(ask({ earlier: ['a', 'b', 'c', 'd'] }).earlier.length, 3),
  'sends the safety line and marks opinions': () => { const t = userText(ask(), facts); assert.match(t, /safety: /); assert.match(t, /opinion: /); },
  'accepts an answer from the record': () => assert.equal(said('Umm Qais was reported at 3 JOD in 2018. Check travel advice, it is a danger-aware area.').ok, true),
  'refuses a made-up price': () => assert.match(said('It costs 12 JOD.').why, /12/),
  'refuses a made-up price in Arabic digits': () => assert.match(said('الدخول ١٢ دينار', {}, ask({ lang: 'ar' })).why, /12/),
  'refuses an unknown id': () => assert.equal(said('Nice place.', { ids: ['petra-hotel'] }).why, 'unknown id'),
  'refuses an answer with no source': () => assert.equal(said('Nice place.', { ids: [] }).why, 'no source'),
  'refuses a claimed booking': () => { assert.equal(said('I have booked it for you.').ok, false); assert.equal(said('تم الحجز', {}, ask({ lang: 'ar' })).ok, false); },
  'refuses a link': () => assert.equal(said('See https://example.com').why, 'link'),
  'refuses the wrong language': () => assert.equal(said('Nice place.', {}, ask({ lang: 'ar' })).why, 'language'),
  'refuses what is not JSON': () => assert.equal(checkAnswer('hello', ask(), facts).ok, false),
  'adds the safety note when the model leaves it out': () => assert.match(said('A quiet Roman city.').body.text, /safety note/),
  'asks for our ids only': () => assert.deepEqual(answerSchema(['a']).properties.ids.items.enum, ['a']),
  'tells the model not to book, in both languages': () => { for (const l of ['en', 'ar']) assert.match(systemPrompt(l), /cannot book/); },
  'goes to the second model when the first is busy': async () => {
    const seen = [];
    const server = http.createServer((q, s) => {
      seen.push(q.url);
      if (seen.length === 1) { s.writeHead(503); return s.end(); }
      s.end(JSON.stringify({ candidates: [{ finishReason: 'STOP', content: { parts: [{ text: JSON.stringify({ answered: true, text: 'A quiet Roman city. Check travel advice for safety.', ids: ['umm-qais'] }) }] } }], usageMetadata: { promptTokenCount: 9, candidatesTokenCount: 4 } }));
    }).listen(0, '127.0.0.1');
    await new Promise((r) => server.once('listening', r));
    const r = ask();
    const reply = await askGemini({ key: 'test', models: ['one', 'two'], system: 's', schema: {}, user: userText(r, facts), deadline: Date.now() + 20000, pause: 1, base: `http://127.0.0.1:${server.address().port}` });
    server.close();
    assert.equal(reply.model, 'two'); assert.equal(checkAnswer(reply.text, r, facts).ok, true);
  },
};
let bad = 0;
for (const [name, run] of Object.entries(cases)) { try { await run(); } catch (e) { bad++; console.log('FAILED', name, e.message); } }
console.log(`${Object.keys(cases).length - bad} of ${Object.keys(cases).length} passed`);
process.exit(bad ? 1 : 0);
