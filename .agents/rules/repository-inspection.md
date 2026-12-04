# Repository inspection

For code navigation, use Serena LSP first. Find declarations with `find_symbol`
or `find_declaration`, implementations with `find_implementations`, and callers
and references with `find_referencing_symbols`. In Serena REPL, call these
operations through `s.lsp`.

Use text search for exact strings, logs, configuration, dynamic registrations,
or candidate files. Confirm a code relationship at the actual call, import,
or registration. Before concluding that a symbol has no consumers, check the
applicable dynamic and external entry points.

If Serena is unavailable or cannot resolve a relationship, use evidence
permitted by the active workflow. Report any material relationship that
remains unresolved. Follow the workflow's own evidence and completion rules.
