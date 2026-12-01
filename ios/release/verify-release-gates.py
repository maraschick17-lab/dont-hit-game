#!/usr/bin/env python3
"""Fail closed before a protected distribution upload; does not grant approval."""
import json
import pathlib
import re
import subprocess
import sys

GATE = 'ios/release/owner-approved-release-gates.json'
WORKFLOW = '.github/workflows/distribution-upload.yml'
TEMPLATE = 'ios/release/distribution-upload.yml.template'
REQUIRED = ('physical_qa_passed', 'privacy_disclosure_approved',
            'export_compliance_approved', 'age_treatment_approved',
            'public_policy_verified', 'distribution_upload_approved')


def git(*args):
    return subprocess.check_output(['git', *args], text=True).strip()


def verify(build):
    if not re.fullmatch(r'[1-9][0-9]*', build):
        raise ValueError('Invalid build number')
    gate = json.loads(pathlib.Path(GATE).read_text())
    if not isinstance(gate, dict) or set(gate) != {'approved_source_commit', 'approved_build_number', *REQUIRED}:
        raise ValueError('Unexpected or missing release approval fields')
    source = gate['approved_source_commit']
    if not isinstance(source, str) or not re.fullmatch(r'[0-9a-f]{40}', source):
        raise ValueError('Expected exact approved source commit SHA')
    if type(gate['approved_build_number']) is not str or gate['approved_build_number'] != build:
        raise ValueError('Approval is for a different build number')
    if any(gate[key] is not True for key in REQUIRED):
        raise ValueError('One or more release approvals are absent')
    # The activation commit must be a direct child of the reviewed candidate.
    # Only the approval record and identical workflow registration may differ.
    parents = git('rev-list', '--parents', '-n', '1', 'HEAD').split()[1:]
    if parents != [source]:
        raise ValueError('Approval commit must directly follow the reviewed source')
    changed = set(git('diff', '--name-only', '--no-renames', source, 'HEAD').splitlines())
    if changed != {GATE, WORKFLOW}:
        raise ValueError('Unexpected source changes after candidate review')
    if git('status', '--porcelain', '--untracked-files=no'):
        raise ValueError('Tracked files changed after checkout')
    if pathlib.Path(WORKFLOW).read_bytes() != pathlib.Path(TEMPLATE).read_bytes():
        raise ValueError('Registered workflow differs from reviewed template')
    print('Release gate record matches reviewed source and requested build; protected owner review remains mandatory.')


if __name__ == '__main__':
    try:
        if len(sys.argv) != 2:
            raise ValueError('Expected requested build number')
        verify(sys.argv[1])
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f'Release gate rejected: {error}', file=sys.stderr)
        sys.exit(2)
