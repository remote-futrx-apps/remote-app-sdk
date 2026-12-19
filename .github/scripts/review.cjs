// Runs on the trusted default branch. Never load PR files or artifacts here.
const marker = '<!-- remote-app-guardrails -->';
const labels = {
  'checking': 'd4c5f9', 'rejected': 'b60205',
  'architecture violation': 'e99695', 'ready for review': '0e8a16',
};
const managed = /^(?:\.github\/|\.development\/|tools\/|AGENTS\.md$)/;
module.exports = async function review({github, context, core}) {
  const repo = context.repo;
  const {pulls, issues, actions} = github.rest;
  const run = context.payload.workflow_run;
  let pr = context.payload.pull_request;
  if (run) {
    if (run.event !== 'pull_request' || !run.head_repository?.owner?.login) return;
    const matches = await github.paginate(pulls.list, {...repo, state:'open', base:'main',
      head: run.head_repository.owner.login + ':' + run.head_branch});
    pr = matches.find(p => p.head.sha === run.head_sha && p.head.repo?.id === run.head_repository.id);
  }
  if (!pr || pr.base.ref !== 'main') return;
  const ref = {...repo, pull_number:pr.number};
  const issue = {...repo, issue_number:pr.number};
  const sha = pr.head.sha;
  const files = await github.paginate(pulls.listFiles, {...ref, per_page:100});
  const protectedChange = files.length >= 3000 ||
    files.some(f => managed.test(f.filename) || managed.test(f.previous_filename || ''));
  let state = 'checking';
  let architecture = false;
  let message = 'Validation pending. FutrX will review this revision after the checks pass.';
  if (protectedChange) {
    state = 'rejected';
    message = 'This submission changes managed SDK files or exceeds the file review limit. Restore tools/, .development/, .github/ and AGENTS.md from main and submit SDK changes separately.';
  } else if (run) {
    const jobs = await github.paginate(actions.listJobsForWorkflowRun, {...repo, run_id:run.id});
    const validate = jobs.find(job => job.name === 'validate');
    const step = validate?.steps?.find(s => s.name === 'Validate package, tests and coverage');
    if (run.conclusion === 'success' && validate?.conclusion === 'success' && step?.conclusion === 'success') {
      state = 'ready for review';
      message = 'Validation passed. FutrX still needs to review and approve this commit before publication.';
    } else {
      state = 'rejected';
      architecture = validate?.steps?.some(s => s.name === 'Check application architecture' && s.conclusion === 'failure');
      message = 'Open the failed check for file annotations and fixes. Run `git fetch origin main --tags` and `tools/check origin/main`. Commit fixes to this same branch and push again. Keep the version while this review is open.';
    }
  }
  const current = async () => {
    const {data} = await pulls.get(ref);
    return data.state === 'open' && data.head.sha === sha && data.base.ref === 'main' ? data : null;
  };
  const comments = await github.paginate(issues.listComments, {...issue, per_page:100});
  const prior = comments.find(c => c.user.login === 'github-actions[bot]' && c.body?.startsWith(marker));
  // A slow opened/synchronize event must not undo the completed result.
  if (!run && prior?.body.includes('<!-- checked ' + sha + ' ')) return;
  if (run && prior) {
    const old = prior.body.match(/<!-- checked ([a-f0-9]+) (\d+) (\d+) -->/);
    if (old && old[1] === sha && (+old[2] > run.id || (+old[2] === run.id && +old[3] > run.run_attempt))) return;
  }
  const fresh = await current();
  if (!fresh) return;
  const wanted = [state];
  if (architecture) wanted.push('architecture violation');
  const existing = fresh.labels.map(l=>l.name);
  const known = await github.paginate(issues.listLabelsForRepo, {...repo, per_page:100});
  for (const name of wanted) {
    if (!known.some(l=>l.name === name)) {
      try { await issues.createLabel({...repo, name, color:labels[name]}); }
      catch (err) { if (err.status !== 422) throw err; }
    }
  }
  if (!await current()) return;
  await issues.addLabels({...issue, labels:wanted});
  for (const name of existing.filter(n=>Object.hasOwn(labels,n) && !wanted.includes(n))) {
    try { await issues.removeLabel({...issue,name}); }
    catch (err) { if (err.status !== 404) throw err; }
  }
  const body = [marker, run ? '<!-- checked ' + sha + ' ' + run.id + ' ' + run.run_attempt + ' -->' : '',
    '**' + state.toUpperCase() + '** · `' + sha.slice(0,8) + '`', '', message, '',
    run ? '[Validation run](' + run.html_url + ')' : '',
    '[Review and resubmission](https://docs.remote.futrx.com/dev/installable-applications/publishing/#respond-to-requested-changes)'].join('\n');
  if (!await current()) return;
  if (prior) await issues.updateComment({...repo,comment_id:prior.id,body});
  else await issues.createComment({...issue,body});
  if (state === 'rejected') core.setFailed('Submission rejected. See the pull request for remediation.');
};
