---
layout: post
title: 'git-secret-removeperson'
date: 2026-12-20 04:29:25 +0000
permalink: git-secret-removeperson
categories: command
---
git-secret-removeperson - removes user's public key from repo keyring.
==================================================================================

## SYNOPSIS

    git secret removeperson <emails or fingerprints>...


## DESCRIPTION
`git-secret-removeperson` - removes public keys for passed email addresses or GPG fingerprints from repo's `git-secret` keyring.

This command is used to begin the process of disallowing a user from encrypting and decrypting secrets with `git-secret`.

If you remove a user's access with `git-secret-removeperson`, and then run `git-secret-reveal` and `git-secret-hide -r`,
that user will no longer be able user to decrypt the hidden files.

If there are two keys for one email in the `git-secret` keyring, either key can decrypt the files.
Removing that email removes both keys; to remove only one, use its fingerprint.


## OPTIONS

    -h  - shows this help.


## MANUAL

Run `man git-secret-removeperson` to see this document.


## SEE ALSO

[git-secret-tell(1)](https://sobolevn.me/git-secret/git-secret-tell), [git-secret-remove(1)](https://sobolevn.me/git-secret/git-secret-remove),
[git-secret-clean(1)](https://sobolevn.me/git-secret/git-secret-clean)
