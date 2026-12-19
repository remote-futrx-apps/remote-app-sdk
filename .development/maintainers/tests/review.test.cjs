const test = require('node:test');
const assert = require('node:assert/strict');
const review = require('../../../.github/scripts/review.cjs');

function fixture() {
  const sha='a'.repeat(40);
  const pr={number:1,head:{sha,repo:{id:3}},base:{ref:'main'},state:'open',labels:[{name:'custom'}]};
  const run={id:5,run_attempt:1,event:'pull_request',head_sha:sha,head_branch:'feature',
    head_repository:{id:3,owner:{login:'org'}},conclusion:'failure',html_url:'https://example.org/run'};
  const state={pr,run,changes:[{filename:'applications/d/demo/application.json'}],comments:[],failures:0,
    steps:[{name:'Check application architecture',conclusion:'failure'}]};
  const issues={
    listLabelsForRepo:()=>[],createLabel:async()=>{},listComments:()=>state.comments,
    addLabels:async({labels})=>labels.forEach(name=>{if(!pr.labels.some(l=>l.name===name))pr.labels.push({name})}),
    removeLabel:async({name})=>{pr.labels=pr.labels.filter(l=>l.name!==name)},
    createComment:async({body})=>state.comments.push({id:9,user:{login:'github-actions[bot]'},body}),
    updateComment:async({body})=>{state.comments[0].body=body}
  };
  const pulls={list:()=>[pr],listFiles:()=>state.changes,get:async()=>({data:pr})};
  const actions={listJobsForWorkflowRun:()=>[{name:'validate',conclusion:run.conclusion,steps:state.steps}]};
  const github={rest:{issues,pulls,actions},paginate:async fn=>fn()};
  state.send=(initial=false)=>review({github,context:{repo:{owner:'org',repo:'demo'},
    payload:initial?{pull_request:pr}:{workflow_run:run}},core:{setFailed:()=>state.failures++}});
  state.labels=()=>pr.labels.map(l=>l.name).sort();
  return state;
}
test('failure rejects, corrected SHA updates the same comment and still needs human review',async()=>{
  const f=fixture();
  await f.send(true);
  assert.deepEqual(f.labels(),['checking','custom']);
  await f.send();
  assert.deepEqual(f.labels(),['architecture violation','custom','rejected']);
  assert.equal(f.failures,1);
  assert.match(f.comments[0].body,/REJECTED/);
  f.pr.head.sha='b'.repeat(40);
  await f.send(true);
  await f.send();
  assert.deepEqual(f.labels(),['checking','custom']);
  f.run.head_sha=f.pr.head.sha; f.run.id++; f.run.conclusion='success';
  f.steps=[{name:'Validate package, tests and coverage',conclusion:'success'}];
  await f.send();
  await f.send(true);
  assert.deepEqual(f.labels(),['custom','ready for review']);
  assert.equal(f.comments.length,1);
  assert.match(f.comments[0].body,/FutrX still needs/);
});
test('rejects renamed SDK files, skipped validation and cancelled runs',async()=>{
  for (const reason of ['managed','skipped','cancelled']) {
    const f=fixture();
    f.run.conclusion=reason==='cancelled'?'cancelled':'success';
    f.steps=[{name:'Validate package, tests and coverage',conclusion:reason==='skipped'?'skipped':'success'}];
    if(reason==='managed') f.changes[0].previous_filename='.github/workflows/validate.yml';
    await f.send();
    assert.deepEqual(f.labels(),['custom','rejected']);
  }
});
test('ignores a closed PR, mismatched source and out-of-order attempts',async()=>{
  const f=fixture();
  f.pr.state='closed';await f.send();
  f.pr.state='open';f.pr.head.repo.id=5;await f.send();
  assert.equal(f.comments.length,0);
  f.pr.head.repo.id=3; f.run.run_attempt=2; await f.send();
  f.run.run_attempt=1;await f.send();assert.equal(f.failures,1);
});
