# 0001 · First target and implementation boundary

Accepted for development. The Windows host exposed WSL distributions but Ubuntu startup returned HCS_E_HYPERV_NOT_INSTALLED. No firmware or Windows settings were changed. Linux ELF remains a separate port requiring a Linux x86-64 machine or working VM, an ELF writer, syscall adapters, a documented entry ABI and the same conformance run.

Keep compiler, runtime, tools, library sources, conformance and language reference in one change set. Split a component only when it has an independent release cycle, stable interface, explicit maintainer and cross-repository tests. The editor, integration action, example collection, proposal archive and organization profile have independent review cycles.

A postfix seed reduces parser and relocation complexity. The checked syntax uses braces and explicit set to avoid whitespace-sensitive parsing and implicit reassignment. The current bootstrap shares native code templates. Rewriting the target interface and templates in the language remains a trust-reduction goal.
