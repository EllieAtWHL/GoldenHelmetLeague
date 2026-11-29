# Project conventions

## Workflow: after merging a PR

Merging a PR isn't the end of the task — always do both of these
straight after, not as a separate later cleanup pass:

1. **Update the Jira ticket the PR delivers.** Transition it to Done
   (via whatever intermediate statuses the workflow requires, e.g.
   To Do → In Progress → Done). A merged PR with its ticket still sitting
   in To Do makes the board lie about what's actually shipped. When you
   make the Done transition, also add a comment on the ticket confirming
   exactly what was delivered (link the merged PR, and call out anything
   that shipped differently than the ticket originally described) — so
   the ticket is a true record of the outcome, not just the plan.
2. **Delete the branch, locally and on the remote.** Once a PR is merged
   and you're happy with it, the branch has done its job — remove it in
   both places so `git branch -a` only ever shows branches that represent
   live work.

If a branch being deleted is the base of another open PR, GitHub will
auto-close that PR (its base ref disappears). Check for stacked PRs
before deleting, and if one does get closed, recreate it targeting the
correct base — check whether it had existing comments/reviews worth
preserving first.

## Apex: throwing errors from `@AuraEnabled` methods

Never hand-roll this pattern in a `catch` block:

```apex
catch (Exception e) {
  Logger.exception('...', e);
  Logger.saveLog();
  throw new AuraHandledException(e.getMessage());
}
```

Nebula Logger's `Logger.exception()` is **documented to save the log and then
rethrow the exception you pass it** (its source ends in `throw apexException;`).
So any `throw` after it in the same catch block never runs — the raw
underlying exception escapes to the client instead of the intended
`AuraHandledException`, and the friendly message never gets shown. This is
intended Nebula behaviour, not a bug (investigated in GHL-24, cause identified
in GHL-43), and is also characterized by a permanent test
(`AuraExceptionHelperTest.characterizationTest_LoggerExceptionAndSaveLogBeforeThrow_CanSwallowTheThrow`).

`Logger.exception()` also returns `void`, so nothing can be chained onto it.
To log an exception **without** rethrowing (e.g. to add HTTP request details
before throwing your own exception), use
`Logger.error(message).setExceptionDetails(e)` instead.

Separately, `AuraHandledException`'s constructor message isn't
guaranteed to be what `.getMessage()` returns later, so `AuraExceptionHelper`
also calls `.setMessage()` explicitly as a defensive habit — this one is
**not confirmed by Salesforce's own docs** either, just commonly recommended
in the developer community. See the ApexDoc on `AuraExceptionHelper.cls` for
the full, honestly-sourced writeup, and GHL-24 in Jira for the investigation.

Use `AuraExceptionHelper.logAndBuild(...)` instead, and let the caller's own
`throw` statement do the throwing:

```apex
catch (Exception e) {
  throw AuraExceptionHelper.logAndBuild('Error doing X', e);
}
```

See the ApexDoc on `AuraExceptionHelper.cls` for the three overloads
(exception-only, message-only, and message-plus-cause) and when to use each.

This applies to every `@AuraEnabled` method across the codebase, not just
the classes it's already been applied to — if you're adding a new one and
it needs to throw a client-facing error, use the helper from the start.

## Apex: test classes must declare what they cover

Deploys use the `RunRelevantTests` test level (GHL-46), which only runs
tests relevant to the deployed metadata. So every Apex test class is
annotated at **class level** (on a method it's a compile error) with the
production classes it covers:

```apex
@IsTest(testFor='ApexClass:ManageDraft, ApexClass:LeagueSetup')
public class ManageDraftTest {
```

List the class under test **plus the classes it calls directly** (and
`TestDataFactory` if the test uses it), so changing a dependency reruns
the tests of everything built on it. Leave `AuraExceptionHelper` out: its
test is `@IsTest(critical=true)` and runs on every deploy anyway. Reserve
`critical=true` for tests like that one that guard behaviour outside the
deploy payload (it characterizes Nebula Logger).

Both annotations need the test class's `apiVersion` to be 66.0 or later.
When adding a new production class, also add it to the `testFor` of the
tests for any class that calls it.
