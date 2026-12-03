---
name: ibm-easy-english
description: Write all prose in this repository (specs, context docs, READMEs, commit bodies, replies) in IBM Easy English style, a controlled English for readers whose first language is not English
---

# IBM Easy English

This repository uses IBM Easy English for all prose. This includes specs in `docs/`, the
`CLAUDE.md` and `README.md` context docs, comments, commit message bodies and replies to the
user. Easy English is a controlled form of English. It makes text easy to read and easy to
translate. Each sentence has one possible meaning.

These rules are a summary of the IBM Easy English guidelines. They are not the full IBM
standard.

## Sentences

1. Keep a sentence to 20 words or fewer when possible. Never use more than 25 words.
2. Put one idea in each sentence. Split a sentence at "and", "but" or "so" if both parts
   are complete ideas.
3. Use the active voice. Write "The router returns 409", not "409 is returned".
4. Use the present tense for facts and behavior. Use the imperative mood for instructions:
   "Add the route."
5. Put conditions first: "If the token expires, the page shows the login screen."
6. Do not use parentheses for important information. Write a separate sentence.

## Words

1. Use one term for one thing. If the spec says "thread", do not also say "discussion" for
   the same thing.
2. Use each word with only one meaning. For example, use "since" only for time, not for
   "because".
3. Do not use phrasal verbs when a single verb exists. Write "remove", not "take out".
   Write "find", not "look up".
4. Do not use idioms, slang, jokes or metaphors. Write "not included", not "on the table".
5. Do not use contractions. Write "does not", not "doesn't".
6. Write "must" for a requirement. Do not write "should" or "may" for a requirement.
   "Should" and "may" are ambiguous.
7. Do not stack more than three nouns. Write "the list of questions for a course", not
   "course question list query".
8. Do not use "etc.", "e.g." or "i.e.". Write "for example" or "that is".

## Clarity

1. Keep "that" in relative clauses: "the file that the page imports".
2. Make every pronoun ("it", "this", "they") point to exactly one noun. If there is a
   doubt, repeat the noun.
3. Use articles ("a", "an", "the") before nouns in sentences.
4. Do not start a sentence with an -ing word that has no clear subject.
5. Use lists for steps or for three or more parallel items. Make each list item the same
   grammatical form.

## What does not change

- Code, identifiers, paths, commands, commit hashes and quoted error text stay exactly as
  they are. Put them in backticks.
- Technical terms from the codebase (`QnaError`, `STAFF`, `Post`) are allowed. Explain a
  term the first time that it appears if a reader might not know it.
- Headings may be short noun phrases.

## Check before you finish

Read each sentence and ask these questions:
- Does it have more than 25 words?
- Does it use the passive voice, a contraction, a phrasal verb or an idiom?
- Does it have more than one possible meaning?

If the answer is yes, rewrite the sentence.
