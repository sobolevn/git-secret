---
layout: post
title: 'git-secret-whoknows'
date: 2026-12-20 14:13:40 +0000
permalink: git-secret-whoknows
categories: command
---
git-secret-whoknows - print email for each key in the keyring.
======================================================================

## SYNOPSIS

    git secret whoknows


## DESCRIPTION
`git-secret-whoknows` - print email addresses allowed to access the secrets in this repo.

To see the fingerprint of each key as well, for use with `tell` or `removeperson`, run this from the top of the repo:

    gpg --homedir .gitsecret/keys --fingerprint


## OPTIONS

    -l  - 'long' output, shows key expiration dates.
    -h  - shows this help.


## MANUAL

Run `man git-secret-whoknows` to see this document.


## SEE ALSO

[git-secret-list(1)](https://sobolevn.me/git-secret/git-secret-list), [git-secret-tell(1)](https://sobolevn.me/git-secret/git-secret-tell),
[git-secret-hide(1)](https://sobolevn.me/git-secret/git-secret-hide), [git-secret-reveal(1)](https://sobolevn.me/git-secret/git-secret-reveal),
[git-secret-cat(1)](https://sobolevn.me/git-secret/git-secret-cat)
