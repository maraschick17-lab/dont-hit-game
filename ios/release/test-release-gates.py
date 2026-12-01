import json, pathlib, subprocess, tempfile, unittest, shutil
SCRIPT=pathlib.Path(__file__).with_name('verify-release-gates.py')
class Gates(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.root=pathlib.Path(self.tmp.name)
        self.git('init','-q'); self.git('config','user.email','qa@example.invalid'); self.git('config','user.name','QA')
        (self.root/'ios/release').mkdir(parents=True); (self.root/'.github/workflows').mkdir(parents=True)
        self.t=self.root/'ios/release/distribution-upload.yml.template'; self.t.write_text('workflow fixture\n')
        self.s=self.root/'ios/release/verify-release-gates.py'; shutil.copyfile(SCRIPT,self.s)
        (self.root/'index.html').write_text('original')
        self.git('add','.'); self.git('commit','-qm','candidate'); self.source=self.git('rev-parse','HEAD').strip()
        self.g=self.root/'ios/release/owner-approved-release-gates.json'; self.w=self.root/'.github/workflows/distribution-upload.yml'
        self.record=dict(approved_source_commit=self.source, approved_build_number='8', **{k:True for k in ['physical_qa_passed','privacy_disclosure_approved','export_compliance_approved','age_treatment_approved','public_policy_verified','distribution_upload_approved']})
    def tearDown(self): self.tmp.cleanup()
    def git(self,*args): return subprocess.check_output(['git',*args],cwd=self.root,text=True)
    def approve(self,workflow='workflow fixture\n'):
        self.g.write_text(json.dumps(self.record)); self.w.write_text(workflow); self.git('add','.'); self.git('commit','-qm','fixture approval')
    def run_gate(self,build='8'):
        return subprocess.run(['python3',str(self.s),build],cwd=self.root,capture_output=True,text=True)
    def test_missing(self): self.assertNotEqual(self.run_gate().returncode,0)
    def test_valid_fixture(self): self.approve(); self.assertEqual(self.run_gate().returncode,0)
    def test_stale_build(self): self.approve(); self.assertNotEqual(self.run_gate('9').returncode,0)
    def test_not_boolean(self): self.record['physical_qa_passed']='true'; self.approve(); self.assertNotEqual(self.run_gate().returncode,0)
    def test_missing_approval(self): del self.record['export_compliance_approved']; self.approve(); self.assertNotEqual(self.run_gate().returncode,0)
    def test_changed_source(self): (self.root/'index.html').write_text('changed'); self.approve(); self.assertNotEqual(self.run_gate().returncode,0)
    def test_changed_workflow(self): self.approve('changed workflow'); self.assertNotEqual(self.run_gate().returncode,0)
    def test_later_commit(self): self.approve(); self.git('commit','--allow-empty','-qm','later'); self.assertNotEqual(self.run_gate().returncode,0)
    def test_dirty(self): self.approve(); (self.root/'index.html').write_text('dirty'); self.assertNotEqual(self.run_gate().returncode,0)
if __name__=='__main__': unittest.main()
