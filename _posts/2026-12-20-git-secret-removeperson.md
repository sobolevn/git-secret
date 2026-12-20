---
layout: post
title: 'git-secret-removeperson'
date: 2026-12-20 22:52:41 +0000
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

If you remove a user's access with `git-secret-removeperson`, and then run `git-secret-reveal` and `git-secret-hide`,
that user will not be able to decrypt the newly encrypted files.
You should also change the secrets themselves, such as passwords and API keys.

If there are two keys for one email in the `git-secret` keyring, either key can decrypt the files.
Removing that email removes both keys; to remove only one, use its fingerprint:

    git secret removeperson user@example.com     # removes every key for user@example.com
    git secret removeperson 3FAE6A8D2B4E9C1F0A7D5E6B8C9D0E1F2A3B4C5D

To see the fingerprints of the keys in the `git-secret` keyring, run this from the top of the repo:

    gpg --homedir .gitsecret/keys --fingerprint


## OPTIONS

    -h  - shows this help.


## MANUAL

Run `man git-secret-removeperson` to see this document.


## SEE ALSO

[git-secret-tell(1)](https://sobolevn.me/git-secret/git-secret-tell), [git-secret-remove(1)](https://sobolevn.me/git-secret/git-secret-remove),
[git-secret-clean(1)](https://sobolevn.me/git-secret/git-secret-clean)
