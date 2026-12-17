# ADR 0001: GitHub Actions reaches AWS through OIDC with exact-match trust policies

Status: Accepted
Date: 2026-12-17

## Context

GitHub Actions has to plan and apply Terraform in our AWS account. The usual
shortcut is an IAM user's access key stored as a GitHub secret. That key never
expires, works from anywhere, and anyone who reads it (a leaked log, a
compromised action, a mistake in a public repo) has the same access until
someone notices and deletes it.

GitHub can instead give each workflow run a short-lived, signed OIDC token that
says which repo, branch, event and environment the run belongs to. AWS can
check that token and swap it for temporary credentials.

## Decision

- IAM trusts GitHub as an OIDC identity provider
  (`token.actions.githubusercontent.com`, audience `sts.amazonaws.com`).
- No AWS access keys are stored in GitHub. The repo has no AWS secrets.
- Four roles, each with a trust policy that uses `StringEquals` on the token's
  `sub` claim:

  | Role | Trusted subject | Permissions |
  | --- | --- | --- |
  | `payments-gh-plan` | `repo:da17@<owner id>/serverless-payments@<repo id>:pull_request` | ReadOnlyAccess, state read, lock files |
  | `payments-gh-apply-dev` | `...:environment:dev` | PowerUserAccess, IAM on `payments-dev-*` |
  | `payments-gh-apply-staging` | `...:environment:staging` | same, for staging |
  | `payments-gh-apply-prod` | `...:environment:prod` | same, for prod |

- The subject uses GitHub's immutable format, with the numeric owner and repo
  IDs. Repos created after 15 July 2026 get this format. The IDs never change,
  so a repo that later reuses our name cannot match.
- Credentials last at most one hour.

## Consequences

What we tested (Step 1.9): we changed the apply roles to `StringLike` with
`repo:da17@<owner id>/*`. A brand-new private repo, `oidc-test`, with no
rules, no environments and no reviewers, then assumed `payments-gh-apply-prod`
from a 10-line workflow. With that wildcard:

- Any repo we own, now or in future, could deploy to any environment,
  including prod.
- The prod approval rule did not apply, because that rule lives in the
  `serverless-payments` repo's environment settings, not in AWS.
- Anyone who could get a workflow to run in any of our repos (a malicious
  dependency, a merged PR in a forgotten side project) would get PowerUser
  access to the account.

We also learned that `StringEquals` treats `*` as a literal character. A
wildcard written with `StringEquals` matches nothing and fails closed, which
can hide the fact that the policy was meant to be broad.

Costs of this decision:

- Each new repo or environment that needs AWS access needs its own explicit
  trust policy entry.
- If the repo is ever moved to another owner, its IDs stay but the owner part
  changes, so the trust policies must be updated.
- A wrong character in the subject fails with
  `Not authorized to perform sts:AssumeRoleWithWebIdentity`, which gives no
  detail. Printing the token's `sub` claim in the workflow is the quickest
  way to debug it.

## Alternatives considered

- **Stored access keys in GitHub secrets.** Rejected: long-lived, usable from
  anywhere, and must be rotated by hand.
- **One trust policy with a wildcard subject (`repo:OWNER/*`).** Rejected:
  shown above to hand prod access to every repo we own.
- **One apply role for all environments.** Rejected: a dev job could deploy
  to prod. Separate roles let AWS enforce the environment boundary, not just
  GitHub.
