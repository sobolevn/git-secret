---
layout: post
title: 'git-secret-tell'
date: 2026-12-20 17:12:03 +0000
permalink: git-secret-tell
categories: command
---
git-secret-tell - adds person who can access private data.
===============================================================

## SYNOPSIS

    git secret tell [-m] [-d dir] [emails or fingerprints]...


## DESCRIPTION
`git-secret tell` - adds user(s) to the list of those able to encrypt/decrypt secrets.

This lets the specified user encrypt new files,
but will not immediately be able to decrypt existing files, which were encrypted without their key.
Files should be re-encrypted with the new keyring by someone who already has access
in order for the new user to be able to decrypt the files.

`git-secret tell` works with email addresses or GPG key fingerprints. It exits with an error if one of the
specified emails is already associated with a key in the `git-secret` repo's keyring, or if your keyring has
more than one key for a specified email. In that case it lists the fingerprints of those keys,
so you can pick the one you want.

Use a fingerprint to say exactly which key to add, for instance when someone has more than one key for their email:

    git secret tell user@example.com     # if there is only one key for user@example.com
    git secret tell 3FAE6A8D2B4E9C1F0A7D5E6B8C9D0E1F2A3B4C5D

To see the fingerprints of the keys for an email in your keyring, run:

    gpg --fingerprint user@example.com

If someone has two keys for one email, you can add both by giving both fingerprints.
Files are encrypted to every key in the `git-secret` keyring, so either key will be able to decrypt them.

Fingerprints are hex strings. Use the full 40-character fingerprint:
shorter key IDs (8 or more characters are accepted) can match more than one key.

Under the hood, `git-secret-tell` searches in the current user's `gnupg` keyring for public key(s) of passed
email(s) or fingerprint(s), then imports the corresponding public key(s) into your `git-secret` repo's keyring.

Versions of `git-secret tell` after `0.3.2` will warn about keys that are expired, revoked, or otherwise invalid.

**Do not manually import secret keys into `git-secret`**. It won't work with imported secret keys anyway.

For more details about how `git-secret` uses public and private keys,
see the documentation for `git-secret-hide` and `git-secret-reveal`.

## OPTIONS

    -m  - uses your current `git config user.email` setting as an identifier for the key.
    -d  - specifies `--homedir` option for `gpg`, basically use this option if your store your keys in a custom location.
    -h  - shows help.


## MANUAL

Run `man git-secret-tell` to see this document.


## SEE ALSO

[git-secret-init(1)](https://sobolevn.me/git-secret/git-secret-init), [git-secret-add(1)](https://sobolevn.me/git-secret/git-secret-add),
[git-secret-hide(1)](https://sobolevn.me/git-secret/git-secret-hide), [git-secret-reveal(1)](https://sobolevn.me/git-secret/git-secret-reveal),
[git-secret-cat(1)](https://sobolevn.me/git-secret/git-secret-cat), [git-secret-removeperson(1)](https://sobolevn.me/git-secret/git-secret-removeperson)
