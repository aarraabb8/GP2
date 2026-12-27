# JordanSide AI: training report

## What was trained
One retrieval (search) model. **No language model was trained or fine-tuned.**

- Base: `potion-multilingual-128M`, cut from 500,353 to 37,026 Arabic and English tokens, 128 dimensions.
- Data: 858 written questions and the texts of 189 records.
- Settings: 40 epochs, learning rate 0.01, temperature 0.07, seed 1. Stored as 8-bit numbers in `assets/ai/search_model.bin` (5.9 MB). Trained on an RTX 4060.
- Scripts: `ai/training/prepare_base.py`, `train_retriever.py`, `export_model.py`. All runs: `experiments.json`.

## Results
| Set | First | Top 3 | Top 5 |
|---|---|---|---|
| Test (80 questions), first round | 80.0% | 91.2% | 96.3% |
| Test, final model | 85.0% | 96.3% | 100% |
| New questions (40), written after round 1 | 85.0% | 95.0% | 97.5% |

Settings were chosen on 39 other questions. After round 1, training questions were added for topics that had failed, so **the final test numbers are optimistic**. The 40 new questions are the fairer number, but they were also written by us. The Dart code gives the same results as Python (`test/assistant_test.dart`).

## Why no language model was fine-tuned
There are no real conversations to learn from, facts change too often to be stored in a model, and a phone cannot run a good Arabic model at a usable size. Search over checked records is easier to correct.
