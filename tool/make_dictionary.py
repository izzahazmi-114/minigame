#!/usr/bin/env python3
"""Builds assets/words/english.txt, the word list used to check typed words
(Word Guess, Word Chain).

It takes the plain lowercase words of 3-10 letters from the system word
list (/usr/share/dict/words, Webster's 2nd, public domain). That list has
no plurals or past tenses; lib/shared/dictionary.dart accepts those by
rule. Run from the project root:

    python3 tool/make_dictionary.py
"""
import os
import re

SRC = '/usr/share/dict/words'
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'words', 'english.txt')

words = set()
with open(SRC) as f:
    for line in f:
        w = line.strip()
        if re.fullmatch(r'[a-z]{3,10}', w):
            words.add(w)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, 'w') as f:
    f.write('\n'.join(sorted(words)))
    f.write('\n')
print(f'{len(words)} words -> {OUT}')
