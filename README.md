# Static page on HashBin, with no stored secret

A template repository. Every push to `main` publishes `site/index.html` to
[HashBin](https://hashbin.org) with a signed build-provenance statement, optionally starts a
[cronly](https://cronly.org) job with the new page's address, and tells a
[subetha](https://subetha.us) topic. The workflow holds **no secret**: it trades its own GitHub
OIDC token for a short-lived [devicebasedauth.org](https://devicebasedauth.org) credential under a
trust policy that matches this repository by its numeric id.

It uses the Actions in [curtcox/dba-actions](https://github.com/curtcox/dba-actions), pinned by
commit: `setup-dba`, `hashbin-publish`, `cronly-job` and `subetha-notify`.

## Use it

1. **Use this template** on GitHub, and clone your new repository.
2. Have a devicebasedauth.org account with some balance, the `dba` CLI enrolled on your machine
   (`dba enroll`), and the `gh` CLI signed in.
3. Run the setup once from the repository:

   ```bash
   bash scripts/setup.sh --topic @me/site --job site-check --route
   ```

   It creates the trust policy (from `dba/trust-policy.json`, with your repository's ids, a grant
   for HashBin, and grants for only the cronly job and subetha topic you name), and sets the
   repository variables `DBA_POLICY`, `CRONLY_JOB` and `SUBETHA_TOPIC`. `--route` also sends this
   repository's pushes to the topic through devicebasedauth.org's GitHub App, if you installed it.
   Leave out `--job` or `--topic` to skip that step. `--dry-run` prints the requests and changes
   nothing. Creating a trust policy needs a recent sign-in and is charged at the `trust_change`
   price.
4. Edit `site/index.html` and push to `main`. The job summary shows the page's address and what
   each step cost.

The policy only matches `.github/workflows/publish.yml` on `refs/heads/main`, for pushes and manual
runs on GitHub-hosted runners. Pull requests (and forks) never get a credential. Delete the policy
on the devicebasedauth.org dashboard to stop publishing at once.

## What CI checks

`.github/workflows/ci.yml` runs on every push and pull request without any account: it checks the
page, lints the scripts, prints the setup plan, and runs the same publish, cronly and subetha steps
against a stub `dba` (`.github/dba-stub/dba`) that answers as the sites would.
`scripts/check-wiring.sh` then checks every request and output. The publish workflow never uses
the stub.

## License

MIT
