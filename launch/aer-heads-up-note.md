Subject: Constructive technical note: Lean 4 cross-reference check on Directives 056, 060, 084, 088 and Manuals 012, 023

Hello AER Regulatory Policy & Directives team,

Ahead of sharing a small open Rules-as-Code demo on LinkedIn next week, I wanted to give your team a constructive heads-up and share the exact findings directly.

We parsed the current public PDFs for Directives 056, 060 (March 2026), 084, and 088, Manuals 012 and 023, along with the King's Printer consolidations of the OGCA, OGCR, Pipeline Act, and Pipeline Rules, into a structured Lean 4 cross-reference checker. Every output row is tied back to the exact PDF URL, SHA-256 digest, clause ID, and text excerpt.

A few small structural items stood out that may be useful during your next routine editorial pass:
- Live directive text still points to several legacy Interim Directives and Informational Letters (such as ID 91-03, ID 2001-03, and IL 93-09 across Directive 056, Directive 060, and Manual 012).
- A handful of internal and cross-document section pointers do not resolve cleanly against the current numbering (for instance, Directive 060 s. 7.4 referencing s. 6.2.4, Manual 012 s. 4.7.5.2 pointing to Directive 060 s. 5.1, and Directive 088 s. 4.1 referencing s. 4.1.2 and Appendix 2).

Alongside the reference index, we built a static Directive 060 + Peace River Directive 084 + Federal SOR/2025-280 pre-flight checker that routes operators to Petrinex or OneStop and explicitly surfaces where human conservation evaluations and resident notifications remain operator/AER judgment calls.

I'd be glad to send over the CSV of traced section pointers or walk through any row if helpful before we publish the walkthrough publicly in a couple of days.

Best regards,
Anthony Cho
