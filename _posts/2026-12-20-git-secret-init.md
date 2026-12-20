---
layout: post
title: 'git-secret-init'
date: 2026-12-20 17:44:10 +0000
permalink: git-secret-init
categories: command
---
git-secret-init - initializes git-secret repository.
====================================================

## SYNOPSIS

    git secret init


## DESCRIPTION
`git-secret-init` - initializes a `git-secret` repo by setting up a `.gitsecret` directory.

`git-secret-init` should be run inside a `git` repo, to create the 
`.gitsecret` directory and initialize the repo for git-secret.
Until a repository is initialized with `git secret init`, all other `git-secret` commands are unavailable.

If a `.gitsecret` directory already exists, `git-secret-init` exits without making any changes.
Otherwise, 

* a .gitsecret directory is created with the sub-directories /keys and /paths,

* The `.gitsecret/keys` subdirectory permission is set to 700 to make gnupg happy,

* these lines are added to `.gitignore`, unless they are already there:

        .gitsecret/keys/random_seed
        .gitsecret/keys/pubring.gpg~
        .gitsecret/keys/pubring.kbx~
        .gitsecret/keys/crls.d/
        !*.secret

gpg may create one or more of the first four in `.gitsecret/keys` as it works: `random_seed` holds its random state,
the `~` files are backups made when the keyring changes, and `crls.d/` caches certificate revocation lists.
They are local files that should not be committed.
The last line keeps encrypted `.secret` files from being ignored.

See [git-secret(7)](https://sobolevn.me/git-secret/git-secret) for information about renaming the .gitsecret
folder with the `SECRETS_DIR` environment variable, and changing the extension `git-secret` uses for secret files
with the `SECRETS_EXTENSION` environment variable.


## OPTIONS

    -h  - shows this help.


## MANUAL

Run `man git-secret-init` to see this document.


## SEE ALSO

[git-secret-usage(1)](https://sobolevn.me/git-secret/git-secret-usage), [git-secret-tell(1)](https://sobolevn.me/git-secret/git-secret-tell)
