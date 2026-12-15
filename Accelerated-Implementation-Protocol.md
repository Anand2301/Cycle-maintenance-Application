## Accelerated Implementation Protocol

Execute all authorized phases sequentially within the existing workspace.

1. Read the master IMPLEMENTATION-ROADMAP.md, reconstructed specification, approved business decisions and relevant previous reports.
2. Perform the required inspection and implementation planning without requesting redundant approval.
3. Automatically proceed with implementation when requirements are already approved.
4. Resolve implementation errors, compilation failures and failed tests within the authorized scope.
5. Preserve all previously passing behavioral assertions.
6. Run mandatory acceptance tests before completing each phase.
7. Create a separate local Git commit for each successfully verified phase when pre-authorized.
8. Update the master roadmap, implementation log and relevant reports after each phase.
9. Automatically continue to the next authorized phase when the current phase passes.
10. Provide one consolidated completion report at the end of the execution package.

### Mandatory stop conditions

Stop and request approval only when:

- An unresolved business decision materially affects implementation.
- A database schema, migration or runtime privilege change is required.
- A destructive operation is required.
- A security invariant cannot be satisfied.
- Existing approved requirements conflict.
- Mandatory acceptance tests cannot be made to pass within scope.
- Credentials or interactive administrator access are required.
- Implementation would exceed the authorized execution package.

### Safety boundaries

- No Neon or production database changes.
- No legacy database access.
- No frozen migration modifications.
- No unrelated source code changes.
- No Git push or merge.
- No bypassing security controls.
- No weakening tests to obtain passing results.
- No fabricated validation results.

Do not stop between authorized phases merely to request another routine approval.
