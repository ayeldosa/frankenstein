FRANKENSTEIN v4.2 – ADS + Databases Endterm (lightweight)
Changes in v4.2 (Databases):
- Question bank 165 -> 275. New: predict-the-output on the practice schema, JOIN/NULL/transaction/trigger traps. 72 of the new answers were executed on PostgreSQL 16, concurrency answers (lost update, serialization failure, NOWAIT, deadlock) checked with two sessions.
- Weak MCQ distractors replaced in 24 existing questions; answers unchanged, so saved progress stays valid.
- Answer checking: short and fill-in answers accept natural variants ("phantom read", "ON clause"); unsure cases go to self-check instead of being marked wrong.
- Spaced repetition intervals shrink as the exam date approaches.
- 3-day crunch plan (Roadmap tab) replaces the 7-day plan; Advanced SQL is optional.
- Practice: "Traps / hard only" filter; wrong answers also show the lesson trap.
- Mock exam: Advanced SQL supplement gets low weight (not in slides).
- SQL workspace: new Traps lab (db-traps-lab.sql) with expected results per block.
Storage keys are unchanged (franken-v2, franken-db-v41), so progress on the same origin is kept. Export a backup from the dashboard before replacing files.
Run locally: python -m http.server 8000, then http://localhost:8000. Deploy by replacing the files in the GitHub Pages root.
SQL: run db-practice.sql first in a dedicated test database in pgAdmin, then db-traps-lab.sql. Browser simulations are educational models, not PostgreSQL execution.
DB exam settings are training defaults, not verified official format.
Materials: Lecture__9.pptx (title says Lecture 7), Lecture10.pptx, Lecture_11.pptx, Lecture_12.pptx, Lecture13.pptx, Lecture 14.pptx, Syllabus Databases 2026.docx. Advanced SQL topics not in slides are marked supplements. No actual lab statements supplied.
