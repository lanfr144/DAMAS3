| Lycée des Arts et Métiers |
| ------------------------- |
| Git Object Store Lab      |
| Git as a Simple Database  |

<table>
<tbody>
<tr class="odd">
<td><p>Lange François</p>
<p>2026-12-06</p>
<p>06/12/2026</p></td>
</tr>
</tbody>
</table>

# Table of Contents

**Aucune entrée de table des matières n'a été trouvée.**

\--- PAGE 1 ---

Git Object Store Lab

Git as a Simple Database

We want to look on Git as a very small database of objects. We focus on: unique identity, how objects link, how they never change, where they live on disk, and how old objects are cleaned.

The goal is to see core ideas of an object database using plain Git commands and by opening files under \`.git\`.

# Learning Objectives

  - See how Git stores objects in folders.

  - Understand object identity: name comes from the content (hash).

  - Learn object kinds: blob (file data), tree (folder list), commit (snapshot), tag (label).

  - Make a commit manually with low-level commands.

  - Find which objects stay alive: branches, tags, HEAD (starting points).

  - See packing: Git compresses many objects to save space.

  - Match Git ideas to database ideas (identity, root set, versions, cleanup).

  - Use low-level commands to look at objects and their sizes.

# Key Terms (Simple)

  - Object: a stored piece of data (blob, tree, commit, tag).

  - Hash: a 40-character code (hex). First 2 characters = folder name; remaining 38 = file name.

  - This hash is the identity.

  - Loose object: one object = one file under ‘.git/objects’ split by hash.

  - Pack file: many objects stored together in one compressed file.

  - Root (starting point): a branch or tag name that points to a commit.

  - HEAD: tells Git "use this branch" or "use this exact commit".

  - Reflog: history of moves of HEAD (recent steps you took).

# How a Loose Object Is Stored (Quick View)

When Git writes a new object it:

1.  Builds the bytes: ‘type SPACE size NUL content’.

2.  Compresses them with zlib.

3.  Splits the hash: first 2 hex characters become a folder, last 38 become the file name.

Example: hash = 'e5d3c4..." \> file path: '.git/objects/e5/d3c4...".

Reason: Splitting avoids too many files in one folder and makes lookup fast.

# Prerequisites

  - Installed Git; you already know "add" / "commit" / simple ‘log’.

# Git Object Database Structure (Overview)

Before starting, learn the main folders inside\`.git\`. Git is a small content-based store plus names pointing to commits:

| .git/         |                                                                                 |
| ------------- | ------------------------------------------------------------------------------- |
| ├-HEAD        | \# Points to current branch ref or direct commit (detached)                     |
| ├config       | \# Repository configuration (not part of object graph)                          |
| ├index        | \# Staging area (in-memory pre-tree; maps paths \> blob hashes + mode)          |
| ├objects/     | \# Object storage root                                                          |
| | ├ aa/bb...  | \# Loose objects (zlib compressed); first 2 hex chars = dir, rest = filename    |
| | L pack/     | \# Packfiles (\*.pack + \*.idx) compressed & delta objects (storage compaction) |
| ├refs/        | \# Reachability roots (names \> commit hashes)                                  |
| | ├heads/     | \# Branch references (e.g., main, featureX)                                     |
| | ├tags/      | \# Tag references (lightweight tag = direct file; annotated tag = tag object)   |
| | L remotes/  | \# Remote-tracking branches                                                     |
| ├logs/        | \# Reflogs (HEAD and refs change history = temporal pointer events)             |
| ├hooks/       | \# Executable scripts (not part of object graph)                                |
| ├info/        | \# Misc. info (e.g., exclude patterns) - not objects                            |
| L packed-refs | \# Consolidated refs when many exist (optimized lookup)                         |

Component roles (simple view):

  - objects/\* (loose): one file per object (raw, never changed).

  - objects/pack/\*: many objects together (compressed, saves space).

  - index’: staging area before writing a tree (next snapshot build list).

  - refs/\*\* & 'HEAD': starting points that keep commits alive.

  - logs/\* (reflog): short history of pointer changes.

  - packed-refs: faster list of many names (combined file).

Loose vs packed:

\--- PAGE 3 ---

  - Loose objects: written right away; one file per object. Easy to write, uses more files.

  - Packed objects: many objects merged; saves space by compression and storing differences.

Identity & navigation:

  - You find an object by its hash path.

  - From a commit: look at its tree \> follow entries \> reach blobs and sub-trees.

  - Git walks from branch/tag names through parent commits and trees to see what is kept.

Garbage collection:

  - Objects not reachable from any branch or tag (and not in recent reflog) can be removed by ‘git gc’.

This mental map will anchor the lab tasks that follow.

# Step 0: Minimal Setup (Short Refresher)

Create an empty repository (we will emphasize objects, not branching strategies):

**ACTION: run these commands**

mkdir demo-odb

cd demo-odb

git init

\+ mkdir demo-odb

\+ cd demo-odb

\+ git init

Initialized empty Git repository in /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git/

Explanation: \`.git\` is our object database root. Everything we inspect lives under it.

Verify:

**ACTION: run these commands**

git status

\+ git status

On branch main

No commits yet

nothing to commit (create/copy files and use "git add" to track)

Should say you are on an initial branch (often "main" with no commits yet.

\> Note: Your default branch name may be ‘main’, ‘master’, or a custom name depending on Git version, global config (‘init.defaultBranch'), or organizational templates. Adjust commands accordingly (e.g., replace main" with your branch name when reading refs).

# Step 1: Seed Objects (Create Initial Snapshot)

Create files:

**ACTION: run these commands**

echo Hello \> hello.txt

mkdir notes

echo Topic \> notes/subject.txt

\+ echo Hello

\+ mkdir notes

\+ echo Topic

Stage and commit:

**ACTION: run these commands**

git add .

git commit -m "First commit"

\+ git add .

\+ git commit -m 'First commit'

On branch main

nothing to commit, working tree clean

Explanation: Staging saves file content as blob objects. Commit writes a tree (folder listing) and a

commit object pointing to that tree (and maybe a parent commit).

Check current commit hash:

**ACTION: run these commands**

git rev-parse HEAD

\+ git rev-parse HEAD

5488629e97634650c28fc358cc016bd5b3dd2d69

Record this hash (e.g., 'a1b2c3...). It identifies the commit by content.

## HEAD: What You Are Looking At

"HEAD tells Git "this is the branch or commit | am using now".

Forms:

  - Symbolic: '.git/HEAD' says ‘ref: refs/heads/main' (points to a branch file that stores the commit hash).

  - Detached: ‘.git/HEAD' stores a commit hash directly (no branch name). Later that commit may be removed if no branch or tag points to it.

Important:

  - HEAD itself does not keep a commit alive; the branch or tag file does.

  - Changing HEAD (checkout/switch) changes which commit you see; old objects stay unchanged.

  - ‘git reflog show lists recent HEAD moves (useful to recover).

Inspect HEAD and its target:

**ACTION: run these commands**

| cat .git/HEAD            | shows either ‘ref: refs/heads/main' or a raw hash               |
| ------------------------ | --------------------------------------------------------------- |
| git symbolic-ref HEAD    | resolves symbolic form, errors if detached                      |
| git rev-parse HEAD       | always yields current commit hash                               |
| cat .git/refs/heads/main | displays hash stored in branch reference (if symbolic)          |
| git reflog show          | chronological list of HEAD positions (temporal pointer history) |

\+ cat .git/HEAD

ref: refs/heads/main

\+ git symbolic-ref HEAD

refs/heads/main

\+ git rev-parse HEAD

5488629e97634650c28fc358cc016bd5b3dd2d69

\+ cat .git/refs/heads/main

5488629e97634650c28fc358cc016bd5b3dd2d69

\+ git reflog show

5488629 (HEAD -\> main) HEAD@{0}: commit (initial): First commit

\> Info: If your repository uses master or another name as the primary branch, the path will be refs/heads/master (or that name). All examples using main should be adapted to match your actual branch.

Detached demonstration (already used later): when you run ‘git checkout --detach \<hash\>", "git/HEAD' changes to contain that hash directly— HEAD now points straight at a commit object;

if no ref later targets it, that commit can become a dangling (unreachable) object after garbage collection grace period.

## Concept: Identity

Git builds a hash like this: "SHA1(type + space + size + NUL + content)’.

Results:

  - If type changes, hash changes (blob vs commit with same content still different).

  - If content changes, new hash; old object stays.

  - Same file content in many commits uses one blob (deduplication).

## Step 2: Inspect Objects

Show commit internals:

**ACTION: run these commands**

git cat-file -p HEAD

\+ git cat-file -p HEAD

tree 35d0f0c82099998fa85c970d97860f3514366aae

author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796578425 +0100

committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796578425 +0100

First commit

You will see lines like:

tree \<treehash\>

author ...

committer ...

First commit

Note the ‘tree’ line; copy ‘\<treehash\>.

Get commit type & size:

**ACTION: run these commands**

git cat-file -t HEAD

git cat-file -s HEAD

\+ git cat-file -t HEAD

commit

\+ git cat-file -s HEAD

221

Inspect raw commit content:

**ACTION: run these commands**

git cat-file -p HEAD

\+ git cat-file -p HEAD

tree 35d0f0c82099998fa85c970d97860f3514366aae

author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796578425 +0100

committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796578425 +0100

Extract the tree hash from the first line.

Inspect tree object:

**ACTION: run these commands**

git cat-file -p \<treehash\>

\+ git cat-file -p 35d0f0c82099998fa85c970d97860f3514366aae

100644 blob e965047ad7c57865823c7d992b1d046ea66edf78 hello.txt

040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

Sample output entries:

100644 blob \<blobhash1\> hello.txt

848888 tree \<subtreehash\> notes

Each entry: ‘mode type hash filename’ — acts like directory listing linking names to object

identities.

Inspect a blob (choose "hello.txt' hash):

**ACTION: run these commands**

git cat-file -p \<blobhash1\>

\+ git cat-file -p e965047ad7c57865823c7d992b1d046ea66edf78

Hello

Expect output: Hello

## Step 3: Manual Object Creation

We want to bypass Working Tree

**ACTION: run these commands**

echo Experimental | git hash-object –stdin

\+ git hash-object --stdin

\+ echo Experimental

dd4d2a91062b44310ec838a9b27b5ec4c819746f

Hash only (no store): see the hash value.

**ACTION: run these commands**

echo Experimental | git hash-object -w –stdin

\+ echo Experimental

\+ git hash-object -w --stdin

dd4d2a91062b44310ec838a9b27b5ec4c819746f

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/dd/4d2a91062b44310ec838a9b27b5ec4c819746f

│ \~ Contenu / changements lisibles :

│ @@ -946,6 +946,9 @@

│ +=== FILE: .git/objects/dd/4d2a91062b44310ec838a9b27b5ec4c819746f \[type: blob | size: 13\] ===

│ +Experimental

└─────────────────────────────────────────────────────────

Store blob permanently (creates file under ‘ git/objects').

Confirm presence:

**ACTION: run these commands**

ls .git/objects/\*/\* | grep $(echo Experimental | git hash-object -w --stdin)

\++ echo Experimental

\++ git hash-object -w --stdin

\+ grep --color=auto dd4d2a91062b44310ec838a9b27b5ec4c819746f

\+ ls --color=auto .git/objects/0f/374b7bd1335ab6fada0e33fb64eedc10327717 .git/objects/35/d0f0c82099998fa85c970d97860f3514366aae .git/objects/54/88629e97634650c28fc358cc016bd5b3dd2d69 .git/objects/96/2800fcb5a09ac25a9f47999adf3581631c5c50 .git/objects/dd/4d2a91062b44310ec838a9b27b5ec4c819746f .git/objects/e9/65047ad7c57865823c7d992b1d046ea66edf78

Locate object file under ".git/objects/\<first2\>/\<rest\>".

Step 4: Cascade: Change \> New Blob \> New Tree \> New Commit

Change ‘hello.txt':

**ACTION: run these commands**

echo "Hello World" \> hello.txt

git add hello.txt

git commit -m "Update greeting"

\+ echo 'Hello World'

\+ git add hello.txt

\+ git commit -m 'Update greeting'

\[main 7bf045f\] Update greeting

1 file changed, 1 insertion(+), 1 deletion(-)

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/2f/b6591829316819a2d30edec4cf8a19bc26c7da

│ .git/objects/55/7db03de997c86a4a028e1ebd3a1ceb225be238

│ .git/objects/7b/f045f96e5ff285517179726228d0105310a96d

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -First commit

│ +Update greeting

│ @@ -912,7 +912,7 @@

│ -100644 e965047ad7c57865823c7d992b1d046ea66edf78 0 hello.txt

│ +100644 557db03de997c86a4a028e1ebd3a1ceb225be238 0 hello.txt

│ @@ -925,13 +925,19 @@

│ +5488629e97634650c28fc358cc016bd5b3dd2d69 7bf045f96e5ff285517179726228d0105310a96d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579751 +0100 commit: Update greeting

│ +5488629e97634650c28fc358cc016bd5b3dd2d69 7bf045f96e5ff285517179726228d0105310a96d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579751 +0100 commit: Update greeting

│ +=== FILE: .git/objects/2f/b6591829316819a2d30edec4cf8a19bc26c7da \[type: tree | size: 69\] ===

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ @@ -943,6 +949,17 @@

│ +=== FILE: .git/objects/55/7db03de997c86a4a028e1ebd3a1ceb225be238 \[type: blob | size: 12\] ===

│ +Hello World

│ +=== FILE: .git/objects/7b/f045f96e5ff285517179726228d0105310a96d \[type: commit | size: 272\] ===

│ +tree 2fb6591829316819a2d30edec4cf8a19bc26c7da

│ +parent 5488629e97634650c28fc358cc016bd5b3dd2d69

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579751 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579751 +0100

│ +Update greeting

│ @@ -953,5 +970,5 @@

│ -5488629e97634650c28fc358cc016bd5b3dd2d69

│ +7bf045f96e5ff285517179726228d0105310a96d

└─────────────────────────────────────────────────────────

Get new commit hash:

**ACTION: run these commands**

git rev-parse HEAD

\+ git rev-parse HEAD

7bf045f96e5ff285517179726228d0105310a96d

Compare commit hash with previous: new file content \> new blob \> new tree \> new commit.

Each layer points to the next. None are edited after creation.

Graph view:

**ACTION: run these commands**

git log --oneline --graph --decorate –all

\+ git log --oneline --graph --decorate --all

\* 7bf045f (HEAD -\> main) Update greeting

\* 5488629 First commit

Shows commit DAG edges.

## Step 5: Reachability Roots & Unreachable Objects

Checkout previous commit:

**ACTION: run these commands**

git checkout --detach HEAD\~1

\+ git checkout --detach HEAD\~1

HEAD is now at 5488629 First commit

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ \~ Contenu / changements lisibles :

│ @@ -2,7 +2,7 @@

│ -ref: refs/heads/main

│ +5488629e97634650c28fc358cc016bd5b3dd2d69

│ @@ -912,7 +912,7 @@

│ -100644 557db03de997c86a4a028e1ebd3a1ceb225be238 0 hello.txt

│ +100644 e965047ad7c57865823c7d992b1d046ea66edf78 0 hello.txt

│ @@ -926,6 +926,7 @@

│ +7bf045f96e5ff285517179726228d0105310a96d 5488629e97634650c28fc358cc016bd5b3dd2d69 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579866 +0100 checkout: moving from main to HEAD\~1

└─────────────────────────────────────────────────────────

Create file in detached state:

**ACTION: run these commands**

echo Detached \> detached.txt

git add detached.txt

git commit -m "Detached commit"

\+ echo Detached

\+ git add detached.txt

\+ git commit -m 'Detached commit'

\[detached HEAD 15218d6\] Detached commit

1 file changed, 1 insertion(+)

create mode 100644 detached.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/15/218d6c8f630fb0fc8338cf3d56d0e2359e185a

│ .git/objects/52/e30ae855848a9562f662d6a75af21bdb19cf25

│ .git/objects/59/8372a85c1ecb4a0b6862a4f60a49391ae98ddc

│ \~ Contenu / changements lisibles :

│ @@ -1,8 +1,8 @@

│ -Update greeting

│ +Detached commit

│ -5488629e97634650c28fc358cc016bd5b3dd2d69

│ +15218d6c8f630fb0fc8338cf3d56d0e2359e185a

│ @@ -912,6 +912,7 @@

│ +100644 598372a85c1ecb4a0b6862a4f60a49391ae98ddc 0 detached.txt

│ @@ -927,6 +928,7 @@

│ +5488629e97634650c28fc358cc016bd5b3dd2d69 15218d6c8f630fb0fc8338cf3d56d0e2359e185a lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579914 +0100 commit: Detached commit

│ @@ -935,6 +937,14 @@

│ +=== FILE: .git/objects/15/218d6c8f630fb0fc8338cf3d56d0e2359e185a \[type: commit | size: 272\] ===

│ +tree 52e30ae855848a9562f662d6a75af21bdb19cf25

│ +parent 5488629e97634650c28fc358cc016bd5b3dd2d69

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579914 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579914 +0100

│ +Detached commit

│ @@ -943,6 +953,11 @@

│ +=== FILE: .git/objects/52/e30ae855848a9562f662d6a75af21bdb19cf25 \[type: tree | size: 109\] ===

│ +100644 blob 598372a85c1ecb4a0b6862a4f60a49391ae98ddc detached.txt

│ +100644 blob e965047ad7c57865823c7d992b1d046ea66edf78 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ @@ -953,6 +968,9 @@

│ +=== FILE: .git/objects/59/8372a85c1ecb4a0b6862a4f60a49391ae98ddc \[type: blob | size: 9\] ===

│ +Detached

└─────────────────────────────────────────────────────────

Return to main branch:

**ACTION: run these commands**

git switch main

\+ git switch main

Warning: you are leaving 1 commit behind, not connected to

any of your branches:

15218d6 Detached commit

If you want to keep it by creating a new branch, this may be a good time

to do so with:

git branch \<new-branch-name\> 15218d6

Switched to branch 'main'

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ \~ Contenu / changements lisibles :

│ @@ -2,7 +2,7 @@

│ -15218d6c8f630fb0fc8338cf3d56d0e2359e185a

│ +ref: refs/heads/main

│ @@ -912,8 +912,7 @@

│ -100644 598372a85c1ecb4a0b6862a4f60a49391ae98ddc 0 detached.txt

│ -100644 e965047ad7c57865823c7d992b1d046ea66edf78 0 hello.txt

│ +100644 557db03de997c86a4a028e1ebd3a1ceb225be238 0 hello.txt

│ @@ -929,6 +928,7 @@

│ +15218d6c8f630fb0fc8338cf3d56d0e2359e185a 7bf045f96e5ff285517179726228d0105310a96d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579946 +0100 checkout: moving from 15218d6c8f630fb0fc8338cf3d56d0e2359e185a to main

└─────────────────────────────────────────────────────────

Detached commits: HEAD points straight to a commit. If later no branch or tag points to it, it can be removed.

List heads and tags (roots):

**ACTION: run these commands**

ls .git/refs/heads

ls .git/refs/tags

\+ ls --color=auto .git/refs/heads

main

\+ ls --color=auto .git/refs/tags

Show reference contents:

**ACTION: run these commands**

cat .git/refs/heads/main

\+ cat .git/refs/heads/main

7bf045f96e5ff285517179726228d0105310a96d

Find dangling (unreachable) objects:

**ACTION: run these commands**

git fsck –dangling

\+ git fsck --dangling

Checking object directories: 100% (256/256), done.

dangling blob dd4d2a91062b44310ec838a9b27b5ec4c819746f

These are like orphaned objects in an object DB eligible for garbage collection.

## Step 6: Annotated Tag Object or Named Pointer

Create annotated tag:

**ACTION: run these commands**

git tag -a v1 -m "Version 1"

git show v1

\+ git tag -a v1 -m 'Version 1'

\+ git show v1

tag v1

Tagger: lanfr144 \<233028507+lanfr144@users.noreply.github.com\>

Date: Sun Dec 6 19:05:33 2026 +0100

Version 1

commit 7bf045f96e5ff285517179726228d0105310a96d (HEAD -\> main, tag: vl, tag: v1)

Author: lanfr144 \<233028507+lanfr144@users.noreply.github.com\>

Date: Sun Dec 6 18:55:51 2026 +0100

Update greeting

diff --git a/hello.txt b/hello.txt

index e965047..557db03 100644

\--- a/hello.txt

\+++ b/hello.txt

@@ -1 +1 @@

\-Hello

\+Hello World

vl

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/e5/223642afcdbacf7a566594052c6b1faf6fa788

│ .git/refs/tags/vl

│ \~ Contenu / changements lisibles :

│ @@ -985,9 +985,20 @@

│ +=== FILE: .git/objects/e5/223642afcdbacf7a566594052c6b1faf6fa788 \[type: tag | size: 157\] ===

│ +object 7bf045f96e5ff285517179726228d0105310a96d

│ +type commit

│ +tag vl

│ +tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796580121 +0100

│ +Version 1

│ +=== FILE: .git/refs/tags/vl ===

│ +e5223642afcdbacf7a566594052c6b1faf6fa788

└─────────────────────────────────────────────────────────

v1

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/12/444fb331d53cf63a572c3a088a275f10e5f5f8

│ .git/refs/tags/v1

│ \~ Contenu / changements lisibles :

│ @@ -937,6 +937,14 @@

│ +=== FILE: .git/objects/12/444fb331d53cf63a572c3a088a275f10e5f5f8 \[type: tag | size: 157\] ===

│ +object 7bf045f96e5ff285517179726228d0105310a96d

│ +type commit

│ +tag v1

│ +tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796580333 +0100

│ +Version 1

│ @@ -999,6 +1007,9 @@

│ +=== FILE: .git/refs/tags/v1 ===

│ +12444fb331d53cf63a572c3a088a275f10e5f5f8

└─────────────────────────────────────────────────────────

Inspect tag type & content:

**ACTION: run these commands**

git rev-parse v1

git cat-file -t v1

git cat-file -p v1

\+ git rev-parse v1

12444fb331d53cf63a572c3a088a275f10e5f5f8

\+ git cat-file -t v1

tag

\+ git cat-file -p v1

object 7bf045f96e5ff285517179726228d0105310a96d

type commit

tag v1

tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796580333 +0100

Version 1

Annotated tag is a name plus message that points to a commit.

## Step 7: Object DB Mapping Table

| Git                | Object DB Term   | Rationale                               |
| ------------------ | ---------------- | --------------------------------------- |
| Hash               | Object ID        | Name made from content, does not change |
| Blob               | Data             | File contents only                      |
| Tree               | Folder           | List of names and hashes                |
| Commit             | Snapshot         | Points to tree + parent commit(s)       |
| Tag                | Named Label      | Human-friendly name + message           |
| Branch ref         | Start Pointer    | Keeps commit reachable                  |
| Reflog entry       | Recent Move      | Records HEAD change                     |
| Pack file          | Compressed Group | Many objects stored together            |
| Garbage Collection | Cleanup          | Removes unreachable objects             |

## Step 8: Internal Structure & Misconceptions

  - Not a query engine: must walk parents and trees manually.

  - Immutability: objects never change after write.

  - History shape: commits link backward only (no cycles).

  - Blob has no filename inside; names live in trees.

  - GC does not edit commits; it only packs and deletes unreachable objects.

## Step 9: Storage Inspection & Troubleshooting

| Action                            | Purpose                    | Notes                                       |
| --------------------------------- | -------------------------- | ------------------------------------------- |
| ‘git cat-file -t «hash»           | Object type                | Ensures hash is correct & reachable         |
| ‘git cat-file -s «hash»           | Object size (decompressed) | Useful for spotting large blobs             |
| ‘git cat-file -p \<hash\>         | Pretty-print / decompress  | Human-readable form (commit/tree/tag)       |
| ‘git Is-tree \<commit\>           | List tree entries          | Directory snapshot at commit                |
| ‘git rev-list –objects \<commit\> | All reachable objects      | Shows transitive closure (reachability set) |
| ‘git fsck --dangling'             | Find unreachable objects   | Potential garbage candidates                |
| ‘git count-objects -v'            | Loose vs packed stats      | Storage health / compaction info            |
| ‘git gc --aggressive'             | Force pack & cleanup       | Demonstrates compaction (delta compression) |
| ‘git verify-pack -v \<packfile\>  | Inspect pack contents      | Shows object types, sizes, deltas           |
| ‘git reflog show                  | Temporal pointer history   | Version chain events (expires over time)    |

## Step 10: Hash Identity Benefits & Trade-offs

Goal: See that same bytes \> same hash (dedup) and changed bytes \> new hash; note cost (need to read file).

**ACTION: run these commands**

| echo SAME \> h1.txt                         |                                |
| ------------------------------------------- | ------------------------------ |
| git hash-object -w h1.txt                   | \# store blob                  |
| echo SAME \> h2.txt                         |                                |
| git hash-object -w h2.txt                   | \# store second identical blob |
| git add h1.txt h2.txt                       |                                |
| git commit -m "Add identical content files" |                                |
| git ls-tree HEAD | grep h1.txt              |                                |
| git ls-tree HEAD | grep h2.txt              | \# hashes should match         |
|                                             |                                |
|                                             |                                |
|                                             |                                |
| \# Change one file (new bytes, new hash)    |                                |
| echo CHANGED \> h2.txt                      |                                |
| git add h2.txt                              |                                |
| git commit -m "Change h2.txt"               |                                |
| git ls-tree HEAD | grep h2.txt              | \# different blob hash now     |

\+ echo SAME

\+ git hash-object -w h1.txt

04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb

\+ echo SAME

\+ git hash-object -w h2.txt

04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb

\+ git add h1.txt h2.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/04/db1f4c9a00f9a070ec4d9c796d521ae37dd3eb

│ \~ Contenu / changements lisibles :

│ @@ -934,6 +934,9 @@

│ +=== FILE: .git/objects/04/db1f4c9a00f9a070ec4d9c796d521ae37dd3eb \[type: blob | size: 5\] ===

│ +SAME

└─────────────────────────────────────────────────────────

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ \~ Contenu / changements lisibles :

│ @@ -912,6 +912,8 @@

│ +100644 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb 0 h1.txt

│ +100644 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb 0 h2.txt

└─────────────────────────────────────────────────────────

\+ git commit -m 'Add identical content files'

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/42/94c0bb3f99d3d574ef8cbedc9e4cd4c13d7029

│ .git/objects/d3/2718c8409dc2674f87e9fc427f728f8f10ccb8

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Detached commit

│ +Add identical content files

│ @@ -931,10 +931,12 @@

│ +7bf045f96e5ff285517179726228d0105310a96d 4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581412 +0100 commit: Add identical content files

│ +7bf045f96e5ff285517179726228d0105310a96d 4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581412 +0100 commit: Add identical content files

│ @@ -966,6 +968,14 @@

│ +=== FILE: .git/objects/42/94c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 \[type: commit | size: 284\] ===

│ +tree d32718c8409dc2674f87e9fc427f728f8f10ccb8

│ +parent 7bf045f96e5ff285517179726228d0105310a96d

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581412 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581412 +0100

│ +Add identical content files

│ @@ -995,6 +1005,12 @@

│ +=== FILE: .git/objects/d3/2718c8409dc2674f87e9fc427f728f8f10ccb8 \[type: tree | size: 137\] ===

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ @@ -1010,7 +1026,7 @@

│ -7bf045f96e5ff285517179726228d0105310a96d

│ +4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029

└─────────────────────────────────────────────────────────

\+ grep --color=auto h1.txt

\+ git ls-tree HEAD

100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

\+ grep --color=auto h2.txt

\+ git ls-tree HEAD

100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h2.txt

\+ echo CHANGED

\+ git add h2.txt

\+ git commit -m 'Change h2.txt'

\[main 934527f\] Change h2.txt

1 file changed, 1 insertion(+), 1 deletion(-)

\+ grep --color=auto h2.txt

\+ git ls-tree HEAD

100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/93/4527f46fae00afccdff17933cd9855bbe1141c

│ .git/objects/e9/d25acc78c93ae353d489e51a83a5aa4dbd802e

│ .git/objects/eb/dde7c5c129a808e33c99c2bf9cbcb91e9f7292

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Add identical content files

│ +Change h2.txt

│ @@ -913,7 +913,7 @@

│ -100644 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb 0 h2.txt

│ +100644 e9d25acc78c93ae353d489e51a83a5aa4dbd802e 0 h2.txt

│ @@ -932,11 +932,13 @@

│ +4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 934527f46fae00afccdff17933cd9855bbe1141c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581626 +0100 commit: Change h2.txt

│ +4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 934527f46fae00afccdff17933cd9855bbe1141c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581626 +0100 commit: Change h2.txt

│ @@ -1002,6 +1004,14 @@

│ +=== FILE: .git/objects/93/4527f46fae00afccdff17933cd9855bbe1141c \[type: commit | size: 270\] ===

│ +tree ebdde7c5c129a808e33c99c2bf9cbcb91e9f7292

│ +parent 4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581626 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581626 +0100

│ +Change h2.txt

│ @@ -1025,8 +1035,17 @@

│ +=== FILE: .git/objects/e9/d25acc78c93ae353d489e51a83a5aa4dbd802e \[type: blob | size: 8\] ===

│ +CHANGED

│ +=== FILE: .git/objects/eb/dde7c5c129a808e33c99c2bf9cbcb91e9f7292 \[type: tree | size: 137\] ===

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029

│ +934527f46fae00afccdff17933cd9855bbe1141c

└─────────────────────────────────────────────────────────

Explanation:

  - Same content: Git reuses one blob (dedup) because hash is content-based.

  - Different content: new blob object created; old blob still reachable through earlier commit.

  - Trade-off: To make the hash, Git reads full file; big files cost more time.

## Step 11: Delta Compression vs Plain Storage

Goal: Create many similar lines; see pack reduce size.

**ACTION: run these commands**

<table>
<thead>
<tr class="header">
<th>echo START &gt; delta.txt</th>
<th></th>
</tr>
</thead>
<tbody>
<tr class="odd">
<td><p>for i in {1..25}</p>
<p>do</p>
<p>echo "Line $i" &gt;&gt; delta.txt</p>
<p>git add delta.txt</p>
<p>git commit -m "delta $i"</p>
<p>done</p></td>
<td></td>
</tr>
<tr class="even">
<td>git count-objects -v</td>
<td># shows many loose objects</td>
</tr>
<tr class="odd">
<td>git gc</td>
<td># normal pack</td>
</tr>
<tr class="even">
<td>git count-objects -v</td>
<td># loose count drops; packs appear</td>
</tr>
<tr class="odd">
<td><p>git verify-pack -v \</p>
<p>$(ls .git/objects/pack/*.idx) |</p>
<p>grep delta.txt</p></td>
<td></td>
</tr>
</tbody>
</table>

\+ echo START

\+ for i in {1..25}

\+ echo 'Line 1'

\+ git add delta.txt

\+ git commit -m 'delta 1'

\[main 72162f8\] delta 1

1 file changed, 2 insertions(+)

create mode 100644 delta.txt

\+ for i in {1..25}

\+ echo 'Line 2'

\+ git add delta.txt

\+ git commit -m 'delta 2'

\[main 402486d\] delta 2

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 3'

\+ git add delta.txt

\+ git commit -m 'delta 3'

\[main 9f14620\] delta 3

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 4'

\+ git add delta.txt

\+ git commit -m 'delta 4'

\[main 3cc897c\] delta 4

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 5'

\+ git add delta.txt

\+ git commit -m 'delta 5'

\[main c6337fa\] delta 5

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 6'

\+ git add delta.txt

\+ git commit -m 'delta 6'

\[main 6ae58a8\] delta 6

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 7'

\+ git add delta.txt

\+ git commit -m 'delta 7'

\[main 105ccc3\] delta 7

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 8'

\+ git add delta.txt

\+ git commit -m 'delta 8'

\[main 72f86d0\] delta 8

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 9'

\+ git add delta.txt

\+ git commit -m 'delta 9'

\[main 294b60c\] delta 9

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 10'

\+ git add delta.txt

\+ git commit -m 'delta 10'

\[main a00426d\] delta 10

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 11'

\+ git add delta.txt

\+ git commit -m 'delta 11'

\[main 890d1b8\] delta 11

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 12'

\+ git add delta.txt

\+ git commit -m 'delta 12'

\[main b2a8f31\] delta 12

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 13'

\+ git add delta.txt

\+ git commit -m 'delta 13'

\[main 6ae2e68\] delta 13

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 14'

\+ git add delta.txt

\+ git commit -m 'delta 14'

\[main 29d6e40\] delta 14

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 15'

\+ git add delta.txt

\+ git commit -m 'delta 15'

\[main 9fb0d80\] delta 15

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 16'

\+ git add delta.txt

\+ git commit -m 'delta 16'

\[main 2f1a37d\] delta 16

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 17'

\+ git add delta.txt

\+ git commit -m 'delta 17'

\[main f6be284\] delta 17

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 18'

\+ git add delta.txt

\+ git commit -m 'delta 18'

\[main bb9e110\] delta 18

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 19'

\+ git add delta.txt

\+ git commit -m 'delta 19'

\[main 582c20c\] delta 19

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 20'

\+ git add delta.txt

\+ git commit -m 'delta 20'

\[main 34e0f0f\] delta 20

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 21'

\+ git add delta.txt

\+ git commit -m 'delta 21'

\[main 337ef28\] delta 21

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 22'

\+ git add delta.txt

\+ git commit -m 'delta 22'

\[main 14af8b4\] delta 22

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 23'

\+ git add delta.txt

\+ git commit -m 'delta 23'

\[main 48272fa\] delta 23

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 24'

\+ git add delta.txt

\+ git commit -m 'delta 24'

\[main 90014f2\] delta 24

1 file changed, 1 insertion(+)

\+ for i in {1..25}

\+ echo 'Line 25'

\+ git add delta.txt

\+ git commit -m 'delta 25'

\[main 81d2548\] delta 25

1 file changed, 1 insertion(+)

\+ git count-objects -v

count: 95

size: 0

in-pack: 0

packs: 0

size-pack: 0

prune-packable: 0

garbage: 0

size-garbage: 0

\+ git gc

Enumerating objects: 94, done.

Counting objects: 100% (94/94), done.

Delta compression using up to 20 threads

Compressing objects: 100% (81/81), done.

Writing objects: 100% (94/94), done.

Total 94 (delta 23), reused 0 (delta 0), pack-reused 0

Enumerating cruft objects: 1, done.

Traversing cruft objects: 1, done.

Counting objects: 100% (1/1), done.

Writing objects: 100% (1/1), done.

Total 1 (delta 0), reused 0 (delta 0), pack-reused 0

\+ git count-objects -v

count: 0

size: 0

in-pack: 95

packs: 2

size-pack: 14

prune-packable: 0

garbage: 0

size-garbage: 0

\+ grep --color=auto delta.txt

\++ ls --color=auto .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.idx .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.idx

\+ git verify-pack -v .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.idx .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.idx

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/info/refs

│ .git/objects/info/commit-graph

│ .git/objects/info/packs

│ .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.idx

│ .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.pack

│ .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.rev

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.idx

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.mtimes

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.pack

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.rev

│ .git/packed-refs

│ - Fichiers supprimés :

│ .git/objects/04/db1f4c9a00f9a070ec4d9c796d521ae37dd3eb

│ .git/objects/0f/374b7bd1335ab6fada0e33fb64eedc10327717

│ .git/objects/12/444fb331d53cf63a572c3a088a275f10e5f5f8

│ .git/objects/15/218d6c8f630fb0fc8338cf3d56d0e2359e185a

│ .git/objects/2f/b6591829316819a2d30edec4cf8a19bc26c7da

│ .git/objects/35/d0f0c82099998fa85c970d97860f3514366aae

│ .git/objects/42/94c0bb3f99d3d574ef8cbedc9e4cd4c13d7029

│ .git/objects/52/e30ae855848a9562f662d6a75af21bdb19cf25

│ .git/objects/54/88629e97634650c28fc358cc016bd5b3dd2d69

│ .git/objects/55/7db03de997c86a4a028e1ebd3a1ceb225be238

│ .git/objects/59/8372a85c1ecb4a0b6862a4f60a49391ae98ddc

│ .git/objects/7b/f045f96e5ff285517179726228d0105310a96d

│ .git/objects/93/4527f46fae00afccdff17933cd9855bbe1141c

│ .git/objects/96/2800fcb5a09ac25a9f47999adf3581631c5c50

│ .git/objects/d3/2718c8409dc2674f87e9fc427f728f8f10ccb8

│ .git/objects/dd/4d2a91062b44310ec838a9b27b5ec4c819746f

│ .git/objects/e5/223642afcdbacf7a566594052c6b1faf6fa788

│ .git/objects/e9/65047ad7c57865823c7d992b1d046ea66edf78

│ .git/objects/e9/d25acc78c93ae353d489e51a83a5aa4dbd802e

│ .git/objects/eb/dde7c5c129a808e33c99c2bf9cbcb91e9f7292

│ .git/refs/heads/main

│ .git/refs/tags/v1

│ .git/refs/tags/vl

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Change h2.txt

│ +delta 25

│ @@ -912,6 +912,7 @@

│ +100644 b0a2ed7e189cd4be7129878768b552959d9bbe9f 0 delta.txt

│ @@ -925,6 +926,13 @@

│ +=== FILE: .git/info/refs ===

│ +81d25485bc9aa7e46932b3821658495a10b4badc refs/heads/main

│ +12444fb331d53cf63a572c3a088a275f10e5f5f8 refs/tags/v1

│ +7bf045f96e5ff285517179726228d0105310a96d refs/tags/v1^{}

│ +e5223642afcdbacf7a566594052c6b1faf6fa788 refs/tags/vl

│ +7bf045f96e5ff285517179726228d0105310a96d refs/tags/vl^{}

│ @@ -933,123 +941,102 @@

│ +934527f46fae00afccdff17933cd9855bbe1141c 72162f8bca9d0e169c9423236b3ef7c48f97a4e1 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582149 +0100 commit: delta 1

│ +72162f8bca9d0e169c9423236b3ef7c48f97a4e1 402486d2c3952cfb89597c2573dc3554bbf3695f lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582149 +0100 commit: delta 2

│ +402486d2c3952cfb89597c2573dc3554bbf3695f 9f14620ce3f96f3e15ccfd02735eb9397e60176c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582150 +0100 commit: delta 3

│ +9f14620ce3f96f3e15ccfd02735eb9397e60176c 3cc897cdb93c95e50f4f7a9e89cd899edb7191c7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582151 +0100 commit: delta 4

│ +3cc897cdb93c95e50f4f7a9e89cd899edb7191c7 c6337fa13748fec73b96084907555e2a8eb6d813 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582151 +0100 commit: delta 5

│ +c6337fa13748fec73b96084907555e2a8eb6d813 6ae58a8f64de924bd053f27ed00656f0fb6508fb lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582152 +0100 commit: delta 6

│ +6ae58a8f64de924bd053f27ed00656f0fb6508fb 105ccc35de10ed0552fe7c2a6cb285c2bee41592 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582152 +0100 commit: delta 7

│ +105ccc35de10ed0552fe7c2a6cb285c2bee41592 72f86d0428cb77b3c0f8fb294393add720927fb8 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582153 +0100 commit: delta 8

│ +72f86d0428cb77b3c0f8fb294393add720927fb8 294b60ca2199b178772b1e8011c053a25462210c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582154 +0100 commit: delta 9

│ +294b60ca2199b178772b1e8011c053a25462210c a00426d16532ea6f49debdec91c05e5a0cac09e8 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582154 +0100 commit: delta 10

│ +a00426d16532ea6f49debdec91c05e5a0cac09e8 890d1b8c37438a5c6137996cb7f50049e31035c9 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582155 +0100 commit: delta 11

│ +890d1b8c37438a5c6137996cb7f50049e31035c9 b2a8f310064630e93e93c4a540508c9209e0efe2 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582156 +0100 commit: delta 12

│ +b2a8f310064630e93e93c4a540508c9209e0efe2 6ae2e6870ffc31d82fcd6498a10e3396676a84c6 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582156 +0100 commit: delta 13

│ +6ae2e6870ffc31d82fcd6498a10e3396676a84c6 29d6e40548fd9252a6533334211d00d3ab131164 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582157 +0100 commit: delta 14

│ +29d6e40548fd9252a6533334211d00d3ab131164 9fb0d80a04a0e19cb138f954fa2df6320543e261 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582158 +0100 commit: delta 15

│ +9fb0d80a04a0e19cb138f954fa2df6320543e261 2f1a37dbac10530e163541c30c9aba24043692dc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582158 +0100 commit: delta 16

│ +2f1a37dbac10530e163541c30c9aba24043692dc f6be284a668bfd7f31aaa9fa6d994a8e667c9f35 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582159 +0100 commit: delta 17

│ +f6be284a668bfd7f31aaa9fa6d994a8e667c9f35 bb9e1107f4906b65d716a52c0767a0cfe07486ca lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582160 +0100 commit: delta 18

│ +bb9e1107f4906b65d716a52c0767a0cfe07486ca 582c20c1aeb954ce801a5ad06f627d0589dbc481 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582160 +0100 commit: delta 19

│ +582c20c1aeb954ce801a5ad06f627d0589dbc481 34e0f0fd3c5c7f62c2a82b95e815b3e0642e26f5 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582161 +0100 commit: delta 20

│ +34e0f0fd3c5c7f62c2a82b95e815b3e0642e26f5 337ef28e9aaa978b89a1d6209858cdbf6d7d7e94 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582161 +0100 commit: delta 21

│ +337ef28e9aaa978b89a1d6209858cdbf6d7d7e94 14af8b410f7e79d015b632c27dd8bf7d725a7fc7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582162 +0100 commit: delta 22

│ +14af8b410f7e79d015b632c27dd8bf7d725a7fc7 48272fa50ab57eaa04787cc6fb0129312e6207c6 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582163 +0100 commit: delta 23

│ +48272fa50ab57eaa04787cc6fb0129312e6207c6 90014f208fb319c17410e385e2f14810e105179a lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582163 +0100 commit: delta 24

│ +90014f208fb319c17410e385e2f14810e105179a 81d25485bc9aa7e46932b3821658495a10b4badc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582164 +0100 commit: delta 25

│ -=== FILE: .git/objects/04/db1f4c9a00f9a070ec4d9c796d521ae37dd3eb \[type: blob | size: 5\] ===

│ -SAME

│ -=== FILE: .git/objects/0f/374b7bd1335ab6fada0e33fb64eedc10327717 \[type: tree | size: 39\] ===

│ -100644 blob 962800fcb5a09ac25a9f47999adf3581631c5c50 subject.txt

│ -=== FILE: .git/objects/12/444fb331d53cf63a572c3a088a275f10e5f5f8 \[type: tag | size: 157\] ===

│ -object 7bf045f96e5ff285517179726228d0105310a96d

│ -type commit

│ -tag v1

│ -tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796580333 +0100

│ -Version 1

│ -=== FILE: .git/objects/15/218d6c8f630fb0fc8338cf3d56d0e2359e185a \[type: commit | size: 272\] ===

│ -tree 52e30ae855848a9562f662d6a75af21bdb19cf25

│ -parent 5488629e97634650c28fc358cc016bd5b3dd2d69

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579914 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579914 +0100

│ -Detached commit

│ -=== FILE: .git/objects/2f/b6591829316819a2d30edec4cf8a19bc26c7da \[type: tree | size: 69\] ===

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -=== FILE: .git/objects/35/d0f0c82099998fa85c970d97860f3514366aae \[type: tree | size: 69\] ===

│ -100644 blob e965047ad7c57865823c7d992b1d046ea66edf78 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -=== FILE: .git/objects/42/94c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 \[type: commit | size: 284\] ===

│ -tree d32718c8409dc2674f87e9fc427f728f8f10ccb8

│ -parent 7bf045f96e5ff285517179726228d0105310a96d

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581412 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581412 +0100

│ -Add identical content files

│ -=== FILE: .git/objects/52/e30ae855848a9562f662d6a75af21bdb19cf25 \[type: tree | size: 109\] ===

│ -100644 blob 598372a85c1ecb4a0b6862a4f60a49391ae98ddc detached.txt

│ -100644 blob e965047ad7c57865823c7d992b1d046ea66edf78 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -=== FILE: .git/objects/54/88629e97634650c28fc358cc016bd5b3dd2d69 \[type: commit | size: 221\] ===

│ -tree 35d0f0c82099998fa85c970d97860f3514366aae

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796578425 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796578425 +0100

│ -First commit

│ -=== FILE: .git/objects/55/7db03de997c86a4a028e1ebd3a1ceb225be238 \[type: blob | size: 12\] ===

│ -Hello World

│ -=== FILE: .git/objects/59/8372a85c1ecb4a0b6862a4f60a49391ae98ddc \[type: blob | size: 9\] ===

│ -Detached

│ -=== FILE: .git/objects/7b/f045f96e5ff285517179726228d0105310a96d \[type: commit | size: 272\] ===

│ -tree 2fb6591829316819a2d30edec4cf8a19bc26c7da

│ -parent 5488629e97634650c28fc358cc016bd5b3dd2d69

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579751 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796579751 +0100

│ -Update greeting

│ -=== FILE: .git/objects/93/4527f46fae00afccdff17933cd9855bbe1141c \[type: commit | size: 270\] ===

│ -tree ebdde7c5c129a808e33c99c2bf9cbcb91e9f7292

│ -parent 4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581626 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796581626 +0100

│ -Change h2.txt

│ -=== FILE: .git/objects/96/2800fcb5a09ac25a9f47999adf3581631c5c50 \[type: blob | size: 6\] ===

│ -Topic

│ -=== FILE: .git/objects/d3/2718c8409dc2674f87e9fc427f728f8f10ccb8 \[type: tree | size: 137\] ===

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -=== FILE: .git/objects/dd/4d2a91062b44310ec838a9b27b5ec4c819746f \[type: blob | size: 13\] ===

│ -Experimental

│ -=== FILE: .git/objects/e5/223642afcdbacf7a566594052c6b1faf6fa788 \[type: tag | size: 157\] ===

│ -object 7bf045f96e5ff285517179726228d0105310a96d

│ -type commit

│ -tag vl

│ -tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796580121 +0100

│ -Version 1

│ -=== FILE: .git/objects/e9/65047ad7c57865823c7d992b1d046ea66edf78 \[type: blob | size: 6\] ===

│ -Hello

│ -=== FILE: .git/objects/e9/d25acc78c93ae353d489e51a83a5aa4dbd802e \[type: blob | size: 8\] ===

│ -CHANGED

│ -=== FILE: .git/objects/eb/dde7c5c129a808e33c99c2bf9cbcb91e9f7292 \[type: tree | size: 137\] ===

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -=== FILE: .git/refs/heads/main ===

│ -934527f46fae00afccdff17933cd9855bbe1141c

│ -=== FILE: .git/refs/tags/v1 ===

│ -12444fb331d53cf63a572c3a088a275f10e5f5f8

│ -=== FILE: .git/refs/tags/vl ===

│ -e5223642afcdbacf7a566594052c6b1faf6fa788

│ +934527f46fae00afccdff17933cd9855bbe1141c 72162f8bca9d0e169c9423236b3ef7c48f97a4e1 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582149 +0100 commit: delta 1

│ +72162f8bca9d0e169c9423236b3ef7c48f97a4e1 402486d2c3952cfb89597c2573dc3554bbf3695f lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582149 +0100 commit: delta 2

│ +402486d2c3952cfb89597c2573dc3554bbf3695f 9f14620ce3f96f3e15ccfd02735eb9397e60176c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582150 +0100 commit: delta 3

│ +9f14620ce3f96f3e15ccfd02735eb9397e60176c 3cc897cdb93c95e50f4f7a9e89cd899edb7191c7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582151 +0100 commit: delta 4

│ +3cc897cdb93c95e50f4f7a9e89cd899edb7191c7 c6337fa13748fec73b96084907555e2a8eb6d813 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582151 +0100 commit: delta 5

│ +c6337fa13748fec73b96084907555e2a8eb6d813 6ae58a8f64de924bd053f27ed00656f0fb6508fb lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582152 +0100 commit: delta 6

│ +6ae58a8f64de924bd053f27ed00656f0fb6508fb 105ccc35de10ed0552fe7c2a6cb285c2bee41592 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582152 +0100 commit: delta 7

│ +105ccc35de10ed0552fe7c2a6cb285c2bee41592 72f86d0428cb77b3c0f8fb294393add720927fb8 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582153 +0100 commit: delta 8

│ +72f86d0428cb77b3c0f8fb294393add720927fb8 294b60ca2199b178772b1e8011c053a25462210c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582154 +0100 commit: delta 9

│ +294b60ca2199b178772b1e8011c053a25462210c a00426d16532ea6f49debdec91c05e5a0cac09e8 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582154 +0100 commit: delta 10

│ +a00426d16532ea6f49debdec91c05e5a0cac09e8 890d1b8c37438a5c6137996cb7f50049e31035c9 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582155 +0100 commit: delta 11

│ +890d1b8c37438a5c6137996cb7f50049e31035c9 b2a8f310064630e93e93c4a540508c9209e0efe2 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582156 +0100 commit: delta 12

│ +b2a8f310064630e93e93c4a540508c9209e0efe2 6ae2e6870ffc31d82fcd6498a10e3396676a84c6 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582156 +0100 commit: delta 13

│ +6ae2e6870ffc31d82fcd6498a10e3396676a84c6 29d6e40548fd9252a6533334211d00d3ab131164 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582157 +0100 commit: delta 14

│ +29d6e40548fd9252a6533334211d00d3ab131164 9fb0d80a04a0e19cb138f954fa2df6320543e261 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582158 +0100 commit: delta 15

│ +9fb0d80a04a0e19cb138f954fa2df6320543e261 2f1a37dbac10530e163541c30c9aba24043692dc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582158 +0100 commit: delta 16

│ +2f1a37dbac10530e163541c30c9aba24043692dc f6be284a668bfd7f31aaa9fa6d994a8e667c9f35 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582159 +0100 commit: delta 17

│ +f6be284a668bfd7f31aaa9fa6d994a8e667c9f35 bb9e1107f4906b65d716a52c0767a0cfe07486ca lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582160 +0100 commit: delta 18

│ +bb9e1107f4906b65d716a52c0767a0cfe07486ca 582c20c1aeb954ce801a5ad06f627d0589dbc481 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582160 +0100 commit: delta 19

│ +582c20c1aeb954ce801a5ad06f627d0589dbc481 34e0f0fd3c5c7f62c2a82b95e815b3e0642e26f5 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582161 +0100 commit: delta 20

│ +34e0f0fd3c5c7f62c2a82b95e815b3e0642e26f5 337ef28e9aaa978b89a1d6209858cdbf6d7d7e94 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582161 +0100 commit: delta 21

│ +337ef28e9aaa978b89a1d6209858cdbf6d7d7e94 14af8b410f7e79d015b632c27dd8bf7d725a7fc7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582162 +0100 commit: delta 22

│ +14af8b410f7e79d015b632c27dd8bf7d725a7fc7 48272fa50ab57eaa04787cc6fb0129312e6207c6 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582163 +0100 commit: delta 23

│ +48272fa50ab57eaa04787cc6fb0129312e6207c6 90014f208fb319c17410e385e2f14810e105179a lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582163 +0100 commit: delta 24

│ +90014f208fb319c17410e385e2f14810e105179a 81d25485bc9aa7e46932b3821658495a10b4badc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582164 +0100 commit: delta 25

│ +=== FILE: .git/objects/info/commit-graph ===

│ +CGPH^A^A^D^@OIDF^@^@^@^@^@^@^@DOIDL^@^@^@^@^@^@^DDCDAT^@^@^@^@^@^@^FM-^HGDA2^@^@^@^@^@^@

│ +M-^\\^@^@^@^@^@^@^@^@^@^@^K^P^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^A^@^@^@^A^@^@^@^A^@^@^@^A^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^E^@^@^@^E^@^@^@^E^@^@^@^E^@^@^@^F^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^H^@^@^@^H^@^@^@^H^@^@^@^H^@^@^@ ^@^@^@ ^@^@^@

│ +^@^@^@

│ +^@^@^@

│ +^@^@^@

│ +^@^@^@

│ +^@^@^@

│ +^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^L^@^@^@^L^@^@^@^L^@^@^@^L^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^X^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^P\\M-L5M-^^PM-m^ERM-\~|\*lM-2M-^EM-BM-\>M-d^UM-^R^TM-/M-^KA^O\~yM-P^UM-62M-B}M-XM-?}rZ^?M-G)K\`M-J\!M-^YM-1xw+^^M-^@^QM-@SM-"Tb\!^L)M-VM-d^EHM-}M-^RRM-\&S34\!^\]^@M-SM-+^S^Qd/^Z7M-\[M-,^PS^N^V5AM-C^LM-^ZM-:$^D6M-^RM-\\3\~M-rM-^NM-^ZM-\*M-^WM-^KM-^IM-\!M-V M-^XXM-MM-?m}\~M-^T4M-\`M-pM-}\<\\^?bM-BM-(+M-^UM-h^UM-3M-\`d.\&M-u\<M-HM-^WM-MM-9\<M-^UM-e^OOzM-^^M-^IM-MM-^IM-^^M-\[qM-^QM-G@$M-^FM-RM-CM-^U,M-{M-^IY|%sM-\\5TM-;M-si\_BM-^TM-@M-;?M-^YM-SM-UtM-oM-^LM-\>M-\\M-^^LM-TM-A=p)H'/M-%

│ +M-5\~M-\*^Dx|M-FM-{^A)1.b^GM-FTM-^HbM-^^M-^WcFPM-BM-^OM-CXM-L^AkM-UM-3M-\]-iX, M-AM-.M-9TM-NM-^@^ZZM-Pob}^EM-^IM-\[M-DM-^AjM-bM-fM-^G^OM-|1M-X/M-MdM-^XM-\!^N3M-^VgjM-^DM-FjM-eM-^JM-^OdM-^M-^RKM-PSM-r\~M-P^FVM-pM-{e^HM-{r^V/M-^KM-JM-^\]^N^VM-^\\M-^T\#\#k\>M-wM-DM-^OM-^WM-$M-arM-xm^D(M-KwM-3M-@M-xM-{)CM-^SM--M-W M-^R^?M-8{M-pEM-yn\_M-rM-^EQqyrb(M-P^PS^PM-)mM-^AM-RTM-^EM-\<M-^ZM-'M-di2M-3M-^B^VXIZ^PM-4M-:M-\\M-^I^M^\[M-^L7CM-^J\\a7M-^YlM-7M-u^@IM-c^P5M-IM-^P^AO M-^OM-3^YM-At^PM-cM-^EM-bM-qH^PM-a^E^WM-^ZM-^SE'M-toM-.^@M-/M-LM-\_M-qy3M-MM-^XUM-;M-a^T^\\M-^\_^Tb^LM-cM-yo\>^UM-LM-}^Bs^M-99\~\`^WlM-^\_M-0M-X

│ +^DM- M-aM-^\\M-18M-yTM-z-M-v2^ECM-baM- ^D\&M-Qe2M-joIM-^M-=M-lM-^QM-@^Z^LM-, M-hM-2M-(M-s^P^FF0M-i\>M-^SM-DM-%@PM-^LM-^R M-\`M-oM-bM-;M-^^^Q^GM-tM-^PkeM-W^VM-%,^GgM- M-OM-\`tM-^FM-JM-F3^?M-\!7HM-\~M-G;M-^V^HI^GU^\*M-^NM-6M-X^SM-vM-\>(JfM-^KM-}^?1M-\*M-)M-zmM-^YJM-^Nf|M-^\_5M-bM-(M-\[8tHM-nM-J3\]M-B^AM-\~M-cM-^D\_M-aM-gM-U^A^@^@^@^Np^@^@^@^@^@^@,k^UM-+^H7M-\]M-\`1M-,^SM-^M-^Q^LM-u^B^Z(M-^PM-yM-\>wM-\\^H^D^@^@^@^Ep^@^@^@^@^@^@hk^UM-+^RM-\>M-3^HM-WqM-uM-hM-w;DM-:M-oM-7J^B+M-7iM-% ^@^@^@^Pp^@^@^@^@^@^@4k^UM-+

│ +M-9M-qM-\`M-\~{M-@:M-^^M-QM-D3

│ +dXM-^PPM-^UaM-^G%^@^@^@^Mp^@^@^@^@^@^@Hk^UM-+^MM-qM-BM-^\_M-UM-yM-a^EWM-zu^VM- M-gM-^RM-^I3n9M-3M-&^@^@^@^Wp^@^@^@^@^@^@Pk^UM-+^NM-7)\[Q^NX\[M-yn^C"M-YN%?M-9%Mq8^@^@^@^Fp^@^@^@^@^@^@dk^UM-+^Q\>t^FM-^R^0f.M-^S1^P^NM-d^DM-^C{^AM-zM-^C\>^@^@^@^Lp^@^@^@^@^@^@\`k^UM-+^QUM-( M-sM-tM-BM-5M-^\_M-VM-X%+|^NM-^J^RM-mM-y^R^U^@^@^@^Vp^@^@^@^@^@^@ k^UM-+^GrM-ZOM-^\]cM-^AM-T^L5M-\_M-\&M-|-^VM-^G^\[M-^?^Y(M-:^@^@^@^Op^@^@^@^@^@^@^Xk^UM-+^EM-S'^XM-H@M-^\]M-BgOM-^GM-iM-|B^?rM-^OM-^O^PM-LM-8^@^@^@^Qp^@^@^@^@^@^@^Lk^UM-($M-^LM-aM-%M-^\\M-pM-\`\`M-\*M-\>@M-,M-1^WM-\[M-^VSM-X0'M-\`^@^@^@^Ap^@^@^@^@^@^@lk^UM-+^S5M-PM-pM-H M-^YM-^YM-^OM-(\\M-^W^MM-^WM-^F^O5^T6jM-.p^@^@^@p^@^@^@^@^@^@^Dk^UM-^\\yM-sM-uM-wM-r^SRM-^XLM-^QM-^^7nM-B^OpM-NFM-^VM-^XR^@^@^@^Zp^@^@^@^@^@^@\\k^UM-+^PBhIVRM-m^CKM-dM-ZM-^AM-^EM-^FM-^VM-^T^@^NM-^F-M-q^@^@^@^Yp^@^@^@^@^@^@Dk^UM-+^LM-oL^SM-^BM-fM-\>"^QYM-xgM-^L;UfM-^@M-R^Ng^Y^@^@^@^\[p^@^@^@^@^@^@(k^UM-+^HgM-\\M-PdM-;M-AIM-:dM-EnM-DM-iM-Sa^@G^@M-^@M-^P^@^@^@^Up^@^@^@^@^@^@^Tk^UM-+^E^\]" 1M-^Ea/^^Q7M-^MM-^P\!^ZM-7M-^OM-&1M-^KT^@^@^@^@p^@^@^@^@^@^@0k^UM-+ /M-6Y^X)1h^YM-"M-S^NM-^M-DM-OM-^J^YM-\<\&M-GM-Z^@^@^@^Kp^@^@^@^@^@^@^Hk^UM-\!M-'M-+\[\!pM-ooiM-@M-^NTM-:wM- M-wq^\]M-8M-F;V^@^@^@^Tp^@^@^@^@^@^@tk^UM-+^TM-taM-yM- =M-)M-i^NM-us^TP^\\M-C^LM-TlrM-Q^L^@^@^@^Xp^@^@^@^@^@^@\<k^UM-+^KM-RM-v7UM-\*%M-lM-DM-HM-mM-VtM-yVx^\\jM-x\`l^@^@^@

│ +p^@^@^@^@^@^@pk^UM-+^SM-kM-\]M-gM-EM-A)M-(^HM-c\<M-^YM-BM-?M-^\\M-\<M-9^^M-^\_rM-^R^@^@^@ p^@^@^@^@^@^@^Pk^UM-(M-z^Q/^CM-^OM-5'TM-a^\_@M-FM-HM-\]|zM-I^CM-FmM-^X^@^@^@^Hp^@^@^@^@^@^@^\\k^UM-+^F^K\]^KM-1QM- ^XM-OcG^ZM-9M-a^VG:M-6M-t8^D^@^@^@^Cp^@^@^@^@^@^@Lk^UM-+^Nb%M-nM-\&QM-uOFVWM-3\~M-\~M-\<M-Ls^\\^NM-^OM^@^@^@^Bp^@^@^@^@^@^@8k^UM-+

│ +M-DM-\>M-^KFM-^D^AM-^\\^Y4M-^JM-^T^\]fM-8M-^IM-8M-1^XM-^G4^@^@^@^Sp^@^@^@^@^@^@@k^UM-+^L^EM-BuM-6M-G cM-BM-JM-^WM-^CM-(M-}M-8^\_M-rM-5M-\[M-^NM-^\[^@^@^@^\\p^@^@^@^@^@^@Xk^UM-+^PM-jiM-^YM-YM-9,bM-^YM- ^X8L M-^ZM-^HIM-^TM-^\[M-\[M-\`^@^@^@^Gp^@^@^@^@^@^@$k^UM-+^GM-^TM-EM-wO^NM-k\<o^HZM-BV^\]YM-^ZM-&\*\]tM-^\_^@^@^@^Dp^@^@^@^@^@^@Tk^UM-+^O^@^@^@^C^@^@^@^H^@^@^@^C^@^@^@^E^@^@^@^F^@^@^@^H^@^@^@^G^@^@^@^A^@^@^@^A^@^@^@^@^@^@^@^H^@^@^@^@^@^@^@^G^@^@^@^E^@^@^@^B^@^@^@^@^@^@^@^C^@^@^@^@^@^@^@ ^@^@^@^D^@^@^@ ^@^@^@^@^@^@^@^A^@^@^@^E^@^@^@^D^@^@^@^D^@^@^@^F^@^@^@^B^@^@^@^FM-ZRM-\<\~\_"S^FtM-VM-u3^TS^@"M-\>M-tM-\`^C

│ +=== FILE: .git/objects/info/packs ===

│ +P pack-b6c95ba1f7af8614dc20435455518e095c908a4a.pack

│ +P pack-c703eeb1731905b8af63479dee9d430309ff9acc.pack

│ +=== FILE: .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.idx (3704 bytes) ===

│ +=== FILE: .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.pack (10029 bytes) ===

│ +=== FILE: .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.rev (428 bytes) ===

│ +=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.idx (1100 bytes) ===

│ +=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.mtimes (56 bytes) ===

│ +=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.pack (54 bytes) ===

│ +=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.rev (56 bytes) ===

│ +=== FILE: .git/packed-refs ===

│ +\# pack-refs with: peeled fully-peeled sorted

│ +81d25485bc9aa7e46932b3821658495a10b4badc refs/heads/main

│ +12444fb331d53cf63a572c3a088a275f10e5f5f8 refs/tags/v1

│ +^7bf045f96e5ff285517179726228d0105310a96d

│ +e5223642afcdbacf7a566594052c6b1faf6fa788 refs/tags/vl

│ +^7bf045f96e5ff285517179726228d0105310a96d

└─────────────────────────────────────────────────────────

Explanation:

Packfile stores similar blobs efficiently (delta compression) like database compaction.

Objects themselves stay immutable; only storage representation changes.

## Step 12: Roots Keep Commits Alive (Branch vs Tag)

Goal: Show commit stays via tag after branch deletion, then becomes dangling when tag removed.

**ACTION: run these commands**

| git checkout -b temproot            |                                     |
| ----------------------------------- | ----------------------------------- |
| echo ROOT \> root.txt               |                                     |
| git add root.txt                    |                                     |
| git commit -m "Root commit"         |                                     |
| git rev-parse HEAD                  | \# record commit R                  |
| git tag -a keepR -m "Keep R"        |                                     |
| git switch main                     |                                     |
| git branch -D temproot              | \# delete branch                    |
| cat .git/refs/tags/keepR            | \# tag still points to R            |
| git fsck --dangling | grep root.txt | \# should NOT show blob as dangling |
| git tag -d keepR \# remove tag root |                                     |
| git fsck --dangling | grep root.txt | \# blob/commit may appear dangling  |

\+ git checkout -b temproot

Switched to a new branch 'temproot'

\+ echo ROOT

\+ git add root.txt

\+ git commit -m 'Root commit'

\[temproot 086d64c\] Root commit

1 file changed, 1 insertion(+)

create mode 100644 root.txt

\+ git rev-parse HEAD

086d64c98b0c5e8bdfa45d5adaaf88b357a63695

\+ git tag -a keepR -m 'Keep R'

\+ git switch main

Switched to branch 'main'

\+ git branch -D temproot

Deleted branch temproot (was 086d64c).

\+ cat .git/refs/tags/keepR

2c3ff5f1bc2a36ab0a6a7092770f3b5bb78fbd76

\+ git fsck --dangling

\+ grep --color=auto root.txt

Checking object directories: 100% (256/256), done.

Checking objects: 100% (95/95), done.

Verifying commits in commit graph: 100% (29/29), done.

\+ git tag -d keepR

Deleted tag 'keepR' (was 2c3ff5f)

\+ git fsck --dangling

\+ grep --color=auto root.txt

Checking object directories: 100% (256/256), done.

Checking objects: 100% (95/95), done.

Verifying commits in commit graph: 100% (29/29), done.

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/08/6d64c98b0c5e8bdfa45d5adaaf88b357a63695

│ .git/objects/2c/3ff5f1bc2a36ab0a6a7092770f3b5bb78fbd76

│ .git/objects/4a/8d1db14dd84f7a94af497fb44cd289001c329e

│ .git/objects/a4/c59d989df335208fca1468bbe272850ba82a12

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -delta 25

│ +Root commit

│ @@ -966,6 +966,9 @@

│ +81d25485bc9aa7e46932b3821658495a10b4badc 81d25485bc9aa7e46932b3821658495a10b4badc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582492 +0100 checkout: moving from main to temproot

│ +81d25485bc9aa7e46932b3821658495a10b4badc 086d64c98b0c5e8bdfa45d5adaaf88b357a63695 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100 commit: Root commit

│ +086d64c98b0c5e8bdfa45d5adaaf88b357a63695 81d25485bc9aa7e46932b3821658495a10b4badc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100 checkout: moving from temproot to main

│ @@ -998,6 +1001,33 @@

│ +=== FILE: .git/objects/08/6d64c98b0c5e8bdfa45d5adaaf88b357a63695 \[type: commit | size: 268\] ===

│ +tree 4a8d1db14dd84f7a94af497fb44cd289001c329e

│ +parent 81d25485bc9aa7e46932b3821658495a10b4badc

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100

│ +Root commit

│ +=== FILE: .git/objects/2c/3ff5f1bc2a36ab0a6a7092770f3b5bb78fbd76 \[type: tag | size: 157\] ===

│ +object 086d64c98b0c5e8bdfa45d5adaaf88b357a63695

│ +type commit

│ +tag keepR

│ +tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100

│ +Keep R

│ +=== FILE: .git/objects/4a/8d1db14dd84f7a94af497fb44cd289001c329e \[type: tree | size: 210\] ===

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob a4c59d989df335208fca1468bbe272850ba82a12 root.txt

│ +=== FILE: .git/objects/a4/c59d989df335208fca1468bbe272850ba82a12 \[type: blob | size: 5\] ===

│ +ROOT

└─────────────────────────────────────────────────────────

Explanation:

  - Branch ref file deleted \> branch root gone; tag kept commit reachable.

  - Removing tag removes last root; commit becomes unreachable (candidate for garbage collection later).

## Step 13: Blob Life Cycle

Goal: Create a blob not in any commit; later attach it with a manual commit.

**ACTION: run these commands**

<table>
<thead>
<tr class="header">
<th><p>echo ORPHAN |</p>
<p>git hash-object -w --stdin</p></th>
<th># create loose blob only (record hash B)</th>
</tr>
</thead>
<tbody>
<tr class="odd">
<td><p>git fsck --dangling |</p>
<p>grep ORPHAN</p></td>
<td># should list blob hash B</td>
</tr>
<tr class="even">
<td></td>
<td># Make file with same content, stage, write tree &amp; manual commit</td>
</tr>
<tr class="odd">
<td>echo ORPHAN &gt; adopt.txt</td>
<td></td>
</tr>
<tr class="even">
<td>git add adopt.txt</td>
<td></td>
</tr>
<tr class="odd">
<td>treehash=$(git write-tree)</td>
<td></td>
</tr>
<tr class="even">
<td><p>commithash=$(echo "Adopt orphan" |</p>
<p>git commit-tree $treehash)</p></td>
<td></td>
</tr>
<tr class="odd">
<td>git update-ref refs/heads/adopt $commithash</td>
<td></td>
</tr>
<tr class="even">
<td><p>git fsck --dangling |</p>
<p>grep ORPHAN</p></td>
<td># blob should no longer be listed</td>
</tr>
</tbody>
</table>

\+ git hash-object -w --stdin

\+ echo ORPHAN

ef71e06a6d2cbd2975cdb942d6ddb89238e6f938

\+ git fsck --dangling

\+ grep --color=auto ORPHAN

Checking object directories: 100% (256/256), done.

Checking objects: 100% (95/95), done.

Verifying commits in commit graph: 100% (29/29), done.

\+ echo ORPHAN

\+ git add adopt.txt

\++ git write-tree

\+ treehash=5b5acbf18e8be07110fd5a7334d98b2b24f09aa8

\++ echo 'Adopt orphan'

\++ git commit-tree 5b5acbf18e8be07110fd5a7334d98b2b24f09aa8

\+ commithash=cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc

\+ git update-ref refs/heads/adopt cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc

\+ grep --color=auto ORPHAN

\+ git fsck --dangling

Checking object directories: 100% (256/256), done.

Checking objects: 100% (95/95), done.

Verifying commits in commit graph: 100% (29/29), done.

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/logs/refs/heads/adopt

│ .git/objects/5b/5acbf18e8be07110fd5a7334d98b2b24f09aa8

│ .git/objects/cf/5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc

│ .git/objects/ef/71e06a6d2cbd2975cdb942d6ddb89238e6f938

│ .git/refs/heads/adopt

│ \~ Contenu / changements lisibles :

│ @@ -912,6 +912,7 @@

│ +100644 ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 0 adopt.txt

│ @@ -970,6 +971,9 @@

│ +=== FILE: .git/logs/refs/heads/adopt ===

│ +0000000000000000000000000000000000000000 cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ @@ -1025,9 +1029,27 @@

│ +=== FILE: .git/objects/5b/5acbf18e8be07110fd5a7334d98b2b24f09aa8 \[type: tree | size: 211\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +=== FILE: .git/objects/cf/5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc \[type: commit | size: 221\] ===

│ +tree 5b5acbf18e8be07110fd5a7334d98b2b24f09aa8

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ +Adopt orphan

│ +=== FILE: .git/objects/ef/71e06a6d2cbd2975cdb942d6ddb89238e6f938 \[type: blob | size: 7\] ===

│ +ORPHAN

│ @@ -1070,3 +1092,6 @@

│ +=== FILE: .git/refs/heads/adopt ===

│ +cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc

└─────────────────────────────────────────────────────────

Explanation:

  - Blob alone = dangling (no path from any root).

  - After creating tree + commit and adding ref, blob becomes reachable.

## Step 14: Reflog Time Travel & Recovery

Goal: Lose a commit tip, then recover using reflog.

**ACTION: run these commands**

echo ONE \> travel.txt; git add travel.txt; git commit -m "Travel 1"

echo TWO \> travel.txt; git add travel.txt; git commit -m "Travel 2"

echo THREE \> travel.txt; git add travel.txt; git commit -m "Travel 3"

git rev-parse HEAD \# record latest H3

git reset --hard HEAD\~1 \# move branch back (dropping tip from visible history)

git reflog show | grep "Travel 3" \# find entry number, e.g. HEAD@{ 2}

git checkout "HEAD@{1}" \# or appropriate index to reach lost commit

git branch recovered \# save recovered commit with new branch

git switch recovered

\+ echo ONE

\+ git add travel.txt

\+ git commit -m 'Travel 1'

\[main a878d5e\] Travel 1

2 files changed, 2 insertions(+)

create mode 100644 adopt.txt

create mode 100644 travel.txt

\+ echo TWO

\+ git add travel.txt

\+ git commit -m 'Travel 2'

\[main 8556b0f\] Travel 2

1 file changed, 1 insertion(+), 1 deletion(-)

\+ echo THREE

\+ git add travel.txt

\+ git commit -m 'Travel 3'

\[main acb0ced\] Travel 3

1 file changed, 1 insertion(+), 1 deletion(-)
┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/0a/a1a36514e4c4e1c60dfa40a5db84ef76773671

│ .git/objects/25/2d60a65558bbf5c2e19d58bb881cba56689c33

│ .git/objects/63/33d309717a57d69a89f7952e6acba59bc86de6

│ .git/objects/85/21d18a170a17aa75752efcf20bbfb3a8e8e334

│ .git/objects/85/56b0fb978d4a186075062da7ef84cdfc0a9ddc

│ .git/objects/85/a31d67d030228779a8a8eeaeb28f221b4424d4

│ .git/objects/a2/628c1e0953c4bbb3f2195093dab29f1f7ee77e

│ .git/objects/a8/78d5e42505ca255a10222aa1df2f971eff0a11

│ .git/objects/ac/b0cedff08cfb3ffc5eb546280a05d38c616a26

│ .git/refs/heads/main

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Root commit

│ +Travel 3

│ @@ -918,6 +918,7 @@

│ +100644 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 0 travel.txt

│ @@ -970,6 +971,9 @@

│ +81d25485bc9aa7e46932b3821658495a10b4badc a878d5e42505ca255a10222aa1df2f971eff0a11 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583088 +0100 commit: Travel 1

│ +a878d5e42505ca255a10222aa1df2f971eff0a11 8556b0fb978d4a186075062da7ef84cdfc0a9ddc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100 commit: Travel 2

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc acb0cedff08cfb3ffc5eb546280a05d38c616a26 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100 commit: Travel 3

│ @@ -1004,6 +1008,9 @@

│ +81d25485bc9aa7e46932b3821658495a10b4badc a878d5e42505ca255a10222aa1df2f971eff0a11 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583088 +0100 commit: Travel 1

│ +a878d5e42505ca255a10222aa1df2f971eff0a11 8556b0fb978d4a186075062da7ef84cdfc0a9ddc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100 commit: Travel 2

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc acb0cedff08cfb3ffc5eb546280a05d38c616a26 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100 commit: Travel 3

│ @@ -1013,6 +1020,18 @@

│ +=== FILE: .git/objects/0a/a1a36514e4c4e1c60dfa40a5db84ef76773671 \[type: blob | size: 6\] ===

│ +THREE

│ +=== FILE: .git/objects/25/2d60a65558bbf5c2e19d58bb881cba56689c33 \[type: tree | size: 249\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ @@ -1037,9 +1056,57 @@

│ +=== FILE: .git/objects/63/33d309717a57d69a89f7952e6acba59bc86de6 \[type: blob | size: 4\] ===

│ +TWO

│ +=== FILE: .git/objects/85/21d18a170a17aa75752efcf20bbfb3a8e8e334 \[type: tree | size: 249\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ +=== FILE: .git/objects/85/56b0fb978d4a186075062da7ef84cdfc0a9ddc \[type: commit | size: 265\] ===

│ +tree 252d60a65558bbf5c2e19d58bb881cba56689c33

│ +parent a878d5e42505ca255a10222aa1df2f971eff0a11

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ +Travel 2

│ +=== FILE: .git/objects/85/a31d67d030228779a8a8eeaeb28f221b4424d4 \[type: tree | size: 249\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob a2628c1e0953c4bbb3f2195093dab29f1f7ee77e travel.txt

│ +=== FILE: .git/objects/a2/628c1e0953c4bbb3f2195093dab29f1f7ee77e \[type: blob | size: 4\] ===

│ +ONE

│ +=== FILE: .git/objects/a8/78d5e42505ca255a10222aa1df2f971eff0a11 \[type: commit | size: 265\] ===

│ +tree 85a31d67d030228779a8a8eeaeb28f221b4424d4

│ +parent 81d25485bc9aa7e46932b3821658495a10b4badc

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583088 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583088 +0100

│ +Travel 1

│ +=== FILE: .git/objects/ac/b0cedff08cfb3ffc5eb546280a05d38c616a26 \[type: commit | size: 265\] ===

│ +tree 8521d18a170a17aa75752efcf20bbfb3a8e8e334

│ +parent 8556b0fb978d4a186075062da7ef84cdfc0a9ddc

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ +Travel 3

│ @@ -1095,3 +1162,6 @@

│ +=== FILE: .git/refs/heads/main ===

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26

└─────────────────────────────────────────────────────────

\+ git rev-parse HEAD

acb0cedff08cfb3ffc5eb546280a05d38c616a26

\+ git reset --hard HEAD\~1

HEAD is now at 8556b0f Travel 2

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/ORIG\_HEAD

│ \~ Contenu / changements lisibles :

│ @@ -4,6 +4,9 @@

│ +=== FILE: .git/ORIG\_HEAD ===

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26

│ @@ -918,7 +921,7 @@

│ -100644 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 0 travel.txt

│ +100644 6333d309717a57d69a89f7952e6acba59bc86de6 0 travel.txt

│ @@ -974,6 +977,7 @@

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26 8556b0fb978d4a186075062da7ef84cdfc0a9ddc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583164 +0100 reset: moving to HEAD\~1

│ @@ -1011,6 +1015,7 @@

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26 8556b0fb978d4a186075062da7ef84cdfc0a9ddc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583164 +0100 reset: moving to HEAD\~1

│ @@ -1163,5 +1168,5 @@

│ -acb0cedff08cfb3ffc5eb546280a05d38c616a26

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc

└─────────────────────────────────────────────────────────

\+ git reflog show

\+ grep --color=auto 'Travel 3'

acb0ced HEAD@{1}: commit: Travel 3

\+ git checkout 'HEAD@{1}'

Note: switching to 'HEAD@{1}'.

You are in 'detached HEAD' state. You can look around, make experimental

changes and commit them, and you can discard any commits you make in this

state without impacting any branches by switching back to a branch.

If you want to create a new branch to retain commits you create, you may

do so (now or later) by using -c with the switch command. Example:

git switch -c \<new-branch-name\>

Or undo this operation with:

git switch -

Turn off this advice by setting config variable advice.detachedHead to false

HEAD is now at acb0ced Travel 3

\+ git branch recovered

\+ git switch recovered

Switched to branch 'recovered'

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/logs/refs/heads/recovered

│ .git/refs/heads/recovered

│ \~ Contenu / changements lisibles :

│ @@ -2,7 +2,7 @@

│ -ref: refs/heads/main

│ +ref: refs/heads/recovered

│ @@ -921,7 +921,7 @@

│ -100644 6333d309717a57d69a89f7952e6acba59bc86de6 0 travel.txt

│ +100644 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 0 travel.txt

│ @@ -978,6 +978,8 @@

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc acb0cedff08cfb3ffc5eb546280a05d38c616a26 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583214 +0100 checkout: moving from main to HEAD@{1}

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26 acb0cedff08cfb3ffc5eb546280a05d38c616a26 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583214 +0100 checkout: moving from acb0cedff08cfb3ffc5eb546280a05d38c616a26 to recovered

│ @@ -1017,6 +1019,9 @@

│ +=== FILE: .git/logs/refs/heads/recovered ===

│ +0000000000000000000000000000000000000000 acb0cedff08cfb3ffc5eb546280a05d38c616a26 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583214 +0100 branch: Created from HEAD

│ @@ -1170,3 +1175,6 @@

│ +=== FILE: .git/refs/heads/recovered ===

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26

└─────────────────────────────────────────────────────────

Explanation:

  - Reflog keeps recent HEAD positions; even after reset you can recover.

  - Creating branch preserves the commit from future garbage collection.

## Step 15: No Indexes — Text Search Walk

Goal: Search for a string; show Git scans history.

**ACTION: run these commands**

echo FINDME \> find.txt

git add find.txt

git commit -m "Add find.txt"

echo CHANGE \>\> find.txt

git add find.txt

git commit -m "Update find.txt"

git log -S FINDME --oneline \# string search across commits

git log -G CHANGE --oneline \# regex search

\+ echo FINDME

\+ git add find.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/81/765ae890f5cc8aa678e98230c88607ac1958c9

│ \~ Contenu / changements lisibles :

│ @@ -917,6 +917,7 @@

│ +100644 81765ae890f5cc8aa678e98230c88607ac1958c9 0 find.txt

│ @@ -1069,6 +1070,9 @@

│ +=== FILE: .git/objects/81/765ae890f5cc8aa678e98230c88607ac1958c9 \[type: blob | size: 7\] ===

│ +FINDME

└─────────────────────────────────────────────────────────

\+ git commit -m 'Add find.txt'

\[recovered 3b13313\] Add find.txt

1 file changed, 1 insertion(+)

create mode 100644 find.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/3b/13313747e0530c2ecb29beb4f3fc8b26275615

│ .git/objects/56/e8ce82b809864af21230d51b3dce4d086fd870

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Travel 3

│ +Add find.txt

│ @@ -981,6 +981,7 @@

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26 3b13313747e0530c2ecb29beb4f3fc8b26275615 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583452 +0100 commit: Add find.txt

│ @@ -1022,6 +1023,7 @@

│ +acb0cedff08cfb3ffc5eb546280a05d38c616a26 3b13313747e0530c2ecb29beb4f3fc8b26275615 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583452 +0100 commit: Add find.txt

│ @@ -1051,6 +1053,14 @@

│ +=== FILE: .git/objects/3b/13313747e0530c2ecb29beb4f3fc8b26275615 \[type: commit | size: 269\] ===

│ +tree 56e8ce82b809864af21230d51b3dce4d086fd870

│ +parent acb0cedff08cfb3ffc5eb546280a05d38c616a26

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583452 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583452 +0100

│ +Add find.txt

│ @@ -1059,6 +1069,16 @@

│ +=== FILE: .git/objects/56/e8ce82b809864af21230d51b3dce4d086fd870 \[type: tree | size: 285\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 81765ae890f5cc8aa678e98230c88607ac1958c9 find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ @@ -1180,5 +1200,5 @@

│ -acb0cedff08cfb3ffc5eb546280a05d38c616a26

│ +3b13313747e0530c2ecb29beb4f3fc8b26275615

└─────────────────────────────────────────────────────────

\+ echo CHANGE

\+ git add find.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/bf/a780f1839e77573e7bd6fc65056c5dd150702b

│ \~ Contenu / changements lisibles :

│ @@ -917,7 +917,7 @@

│ -100644 81765ae890f5cc8aa678e98230c88607ac1958c9 0 find.txt

│ +100644 bfa780f1839e77573e7bd6fc65056c5dd150702b 0 find.txt

│ @@ -1141,6 +1141,10 @@

│ +=== FILE: .git/objects/bf/a780f1839e77573e7bd6fc65056c5dd150702b \[type: blob | size: 14\] ===

│ +FINDME

│ +CHANGE

└─────────────────────────────────────────────────────────

\+ git commit -m 'Update find.txt'

\[recovered 66523f6\] Update find.txt

1 file changed, 1 insertion(+)

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/66/523f6049660c6e6bbb05f788527f7090847d06

│ .git/objects/af/aaa6c864edcc387fcac32bc0eda32af313a9d0

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Add find.txt

│ +Update find.txt

│ @@ -982,6 +982,7 @@

│ +3b13313747e0530c2ecb29beb4f3fc8b26275615 66523f6049660c6e6bbb05f788527f7090847d06 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583479 +0100 commit: Update find.txt

│ @@ -1024,6 +1025,7 @@

│ +3b13313747e0530c2ecb29beb4f3fc8b26275615 66523f6049660c6e6bbb05f788527f7090847d06 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583479 +0100 commit: Update find.txt

│ @@ -1090,6 +1092,14 @@

│ +=== FILE: .git/objects/66/523f6049660c6e6bbb05f788527f7090847d06 \[type: commit | size: 272\] ===

│ +tree afaaa6c864edcc387fcac32bc0eda32af313a9d0

│ +parent 3b13313747e0530c2ecb29beb4f3fc8b26275615

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583479 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583479 +0100

│ +Update find.txt

│ @@ -1141,6 +1151,16 @@

│ +=== FILE: .git/objects/af/aaa6c864edcc387fcac32bc0eda32af313a9d0 \[type: tree | size: 285\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ @@ -1204,5 +1224,5 @@

│ -3b13313747e0530c2ecb29beb4f3fc8b26275615

│ +66523f6049660c6e6bbb05f788527f7090847d06

└─────────────────────────────────────────────────────────

\+ git log -S FINDME --oneline

3b13313 Add find.txt

\+ git log -G CHANGE --oneline

66523f6 (HEAD -\> recovered) Update find.txt

934527f Change h2.txt

Explanation:

  - \`-S\` and \`-G\` scan commit history without prebuilt content indexes.

  - Gitreads diffs; no fast index structure like a database B-Tree.

  - Simpler storage, slower large searches.

After finishing Steps 10—15 you have seen each concept by action (identity, compression, roots,

life cycle, temporal recovery, search mechanics).

\<\!-- Core Plumbing Commands moved to end as reference --\>

| Command                                           | Category     | Purpose                            |
| ------------------------------------------------- | ------------ | ---------------------------------- |
| ‘git rev-parse HEAD'                              | Identity     | Resolve branch name to commit hash |
| ‘git cat-file -t «hash»                           | Inspection   | Show object type                   |
| ‘git cat-file -s «hash»                           | Inspection   | Show decompressed size             |
| ‘git cat-file -p \<hash\>                         | Inspection   | Pretty print / decompress          |
| ‘git Is-tree \<commit\>                           | Structure    | List tree entries                  |
| ‘git rev-list --objects \<commit\>                | Reachability | All reachable objects              |
| ‘git hash-object -w \<file\>                      | Creation     | Store file as blob directly        |
| ‘echo data | git hash-object -w --stdin'          | Creation     |                                    |
| ‘git write-tree'                                  | Creation     | Make tree from index               |
| "echo "msg" | git commit-tree \<treehash\>        | Creation     |                                    |
| ‘git update-ref refs/heads/manual \<commithash\>‘ | Roots        | Attach commit to branch            |
| ‘git tag -a vX «commithash» - m "Release"‘        | Roots        | Create annotated tag               |
|                                                   |              |                                    |
| ‘git fsck --dangling'                             | Integrity    | List unreachable objects           |
| ‘git count-objects -v'                            | Storage      | Loose vs packed stats              |
| ‘git gc --aggressive'                             | Storage      | Pack & compress objects            |
| ‘git verify-pack -v .git/objects/pack/\*.idx      | Storage      | Inspect pack entries               |
| ‘git reflog show                                  | Temporal     | HEAD move history                  |

## Step 16: Manual Commit Construction

Goal: Build a commit without high-level ‘git commit’.

**ACTION: run these commands**

\# 1. Create blob

echo Manual \> manual.txt

git hash-object -w manual. Cvt \# outputs \<blobhash\>

\# 2. Stage and write tree

git add manual.txt

treehash=$(git write-tree)

echo $treehash

\# 3. Create commit manually (no parent)

commithash=$(echo "Manual root" | git commit-tree $treehash)

echo $commithash

\# 4. Attach to a ref

git update-ref refs/heads/manual $commithash

\# 5. Inspect

git cat-file -p $commithash

git ls-tree $commithash

echo Manual \> manual.txt

git hash-object -w manual. Cvt \# outputs \<blobhash\>

\# 2. Stage and write tree

git add manual.txt

treehash=$(git write-tree)

echo $treehash

\# 3. Create commit manually (no parent)

commithash=$(echo "Manual root" | git commit-tree $treehash)

echo $commithash

\# 4. Attach to a ref

git update-ref refs/heads/manual $commithash

\# 5. Inspect

git cat-file -p $commithash

git ls-tree $commithash

\+ echo Manual

\+ git hash-object -w manual. Cvt

fatal: could not open 'manual.' for reading: No such file or directory

\+ git add manual.txt

\++ git write-tree

\+ treehash=b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

\+ echo b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

\++ echo 'Manual root'

\++ git commit-tree b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

\+ commithash=a448caa799795b0749a98e0ddf00aede8bd8096d

\+ echo a448caa799795b0749a98e0ddf00aede8bd8096d

a448caa799795b0749a98e0ddf00aede8bd8096d

\+ git update-ref refs/heads/manual a448caa799795b0749a98e0ddf00aede8bd8096d

\+ git cat-file -p a448caa799795b0749a98e0ddf00aede8bd8096d

tree b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

Manual root

\+ git ls-tree a448caa799795b0749a98e0ddf00aede8bd8096d

100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/logs/refs/heads/manual

│ .git/objects/95/9dc3b40ced75dbc1c9b12026e0f9ec35eb59ee

│ .git/objects/a4/48caa799795b0749a98e0ddf00aede8bd8096d

│ .git/objects/b0/e5129ba18c4ecc949da3fc30063fb29ed5baa9

│ .git/refs/heads/manual

│ \~ Contenu / changements lisibles :

│ @@ -921,6 +921,7 @@

│ +100644 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee 0 manual.txt

│ @@ -1022,6 +1023,9 @@

│ +=== FILE: .git/logs/refs/heads/manual ===

│ +0000000000000000000000000000000000000000 a448caa799795b0749a98e0ddf00aede8bd8096d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ @@ -1129,9 +1133,19 @@

│ +=== FILE: .git/objects/95/9dc3b40ced75dbc1c9b12026e0f9ec35eb59ee \[type: blob | size: 7\] ===

│ +Manual

│ +=== FILE: .git/objects/a4/48caa799795b0749a98e0ddf00aede8bd8096d \[type: commit | size: 220\] ===

│ +tree b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ +Manual root

│ @@ -1161,6 +1175,17 @@

│ +=== FILE: .git/objects/b0/e5129ba18c4ecc949da3fc30063fb29ed5baa9 \[type: tree | size: 323\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ @@ -1223,6 +1248,9 @@

│ +=== FILE: .git/refs/heads/manual ===

│ +a448caa799795b0749a98e0ddf00aede8bd8096d

└─────────────────────────────────────────────────────────

Before step 4 the commit is invisible to "git log’ because no branch points to it.

## Step 17: Pack File Exploration

Goal: Create many similar commits then pack. See Compression & Delta

**ACTION: run these commands**

for i in {1..20}; do

echo "$i" \>\> seq.txt

git add seq.txt

git commit -m "seq $i"

done

git count-objects -v \# Many loose objects

git gc --aggressive \# Force packing

git count-objects -v \# Loose count drops; pack appears

ls .git/objects/pack

git verify-pack -v $(ls .git/objects/pack/\*.idx)

\+ for i in {1..20}

\+ echo 1

\+ git add seq.txt

\+ git commit -m 'seq 1'

\[recovered 3326347\] seq 1

2 files changed, 2 insertions(+)

create mode 100644 manual.txt

create mode 100644 seq.txt

\+ for i in {1..20}

\+ echo 2

\+ git add seq.txt

\+ git commit -m 'seq 2'

\[recovered faea5dd\] seq 2

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 3

\+ git add seq.txt

\+ git commit -m 'seq 3'

\[recovered 6c61a8c\] seq 3

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 4

\+ git add seq.txt

\+ git commit -m 'seq 4'

\[recovered ecbb058\] seq 4

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 5

\+ git add seq.txt

\+ git commit -m 'seq 5'

\[recovered 5a0cefa\] seq 5

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 6

\+ git add seq.txt

\+ git commit -m 'seq 6'

\[recovered 81a1bb1\] seq 6

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 7

\+ git add seq.txt

\+ git commit -m 'seq 7'

\[recovered 71fe80a\] seq 7

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 8

\+ git add seq.txt

\+ git commit -m 'seq 8'

\[recovered 1e575d1\] seq 8

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 9

\+ git add seq.txt

\+ git commit -m 'seq 9'

\[recovered 2e5bb7e\] seq 9

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 10

\+ git add seq.txt

\+ git commit -m 'seq 10'

\[recovered e73631f\] seq 10

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 11

\+ git add seq.txt

\+ git commit -m 'seq 11'

\[recovered 8d5527f\] seq 11

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 12

\+ git add seq.txt

\+ git commit -m 'seq 12'

\[recovered 5a90736\] seq 12

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 13

\+ git add seq.txt

\+ git commit -m 'seq 13'

\[recovered 27615b5\] seq 13

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 14

\+ git add seq.txt

\+ git commit -m 'seq 14'

\[recovered f47a631\] seq 14

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 15

\+ git add seq.txt

\+ git commit -m 'seq 15'

\[recovered 52a3edf\] seq 15

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 16

\+ git add seq.txt

\+ git commit -m 'seq 16'

\[recovered c225faa\] seq 16

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 17

\+ git add seq.txt

\+ git commit -m 'seq 17'

\[recovered 88514da\] seq 17

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 18

\+ git add seq.txt

\+ git commit -m 'seq 18'

\[recovered bd703ab\] seq 18

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 19

\+ git add seq.txt

\+ git commit -m 'seq 19'

\[recovered dc83a86\] seq 19

1 file changed, 1 insertion(+)

\+ for i in {1..20}

\+ echo 20

\+ git add seq.txt

\+ git commit -m 'seq 20'

\[recovered 714e5b9\] seq 20

1 file changed, 1 insertion(+)

\+ git count-objects -v

count: 85

size: 0

in-pack: 95

packs: 2

size-pack: 14

prune-packable: 0

garbage: 0

size-garbage: 0

\+ git gc --aggressive

Enumerating objects: 178, done.

Counting objects: 100% (178/178), done.

Delta compression using up to 20 threads

Compressing objects: 100% (138/138), done.

Writing objects: 100% (178/178), done.

Total 178 (delta 78), reused 46 (delta 0), pack-reused 0

Enumerating cruft objects: 2, done.

Traversing cruft objects: 3, done.

Counting objects: 100% (2/2), done.

Writing objects: 100% (2/2), done.

Total 2 (delta 0), reused 1 (delta 0), pack-reused 0

\+ git count-objects -v

count: 0

size: 0

in-pack: 180

packs: 2

size-pack: 20

prune-packable: 0

garbage: 0

size-garbage: 0

\+ ls --color=auto .git/objects/pack

pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.idx pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.rev pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.rev

pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.mtimes pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.idx

pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.pack pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.pack

\++ ls --color=auto .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.idx .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.idx

\+ git verify-pack -v .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.idx .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.idx

2c3ff5f1bc2a36ab0a6a7092770f3b5bb78fbd76 tag 157 143 12

dd4d2a91062b44310ec838a9b27b5ec4c819746f blob 13 22 155

non delta: 2 objects

.git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.pack: ok

714e5b90402aeee2e721c60dab96845bb3d85580 commit 263 161 12

dc83a86552a2be669a09455d1804029682740de5 commit 263 163 173

bd703ab7348f29132d34f5c68441a75ee1c304d7 commit 263 161 336

c225faa3902767a3b4a1754b3a1ea1c7350a056d commit 263 160 497

88514dabfc5c9c88532158fcebbad94499e16a11 commit 263 161 657

52a3edf2c88fce965fa66d777a894724ca26367b commit 263 161 818

27615b5656415f5f1215a17023c74c5387b9e854 commit 263 161 979

f47a631834d2147fcade9838233a49cae621ceb1 commit 263 161 1140

5a907362e97a64179f11cee67c616e4ca04b99f7 commit 263 162 1301

e73631f2cd17c1e832dea67fda76617a7faff36a commit 263 160 1463

8d5527f0c37fbc98aead7883ac674f88dd59e2fc commit 263 162 1623

71fe80a78a835f8449d8f199ea228e14c1f73350 commit 262 161 1785

1e575d17238f3dbf49bc712c6d89b3762dfa138d commit 262 162 1946

2e5bb7e09aab0f7c90c469e5ce0921afbc147a5c commit 262 162 2108

5a0cefa95a231cb3809164fe14f35150d8f0fd27 commit 262 161 2270

81a1bb1c527eabc5a69e7ae1d06aeb7c718d80a5 commit 262 160 2431

ecbb0582a37564c50f0744ad68810a8f013c7795 commit 262 161 2591

faea5dd3d6e0855fb5a46e7435634cdc4eb21b9b commit 262 159 2752

6c61a8c1509d1c859a6b8d0da7da64a252571199 commit 262 161 2911

33263477ec0317978325b8cdeb7da83ee80ff12f commit 262 161 3072

a448caa799795b0749a98e0ddf00aede8bd8096d commit 83 94 3233 1 ecbb0582a37564c50f0744ad68810a8f013c7795

66523f6049660c6e6bbb05f788527f7090847d06 commit 272 170 3327

3b13313747e0530c2ecb29beb4f3fc8b26275615 commit 269 165 3497

8556b0fb978d4a186075062da7ef84cdfc0a9ddc commit 265 165 3662

acb0cedff08cfb3ffc5eb546280a05d38c616a26 commit 265 164 3827

086d64c98b0c5e8bdfa45d5adaaf88b357a63695 commit 268 165 3991

a878d5e42505ca255a10222aa1df2f971eff0a11 commit 83 93 4156 1 086d64c98b0c5e8bdfa45d5adaaf88b357a63695

294b60ca2199b178772b1e8011c053a25462210c commit 264 161 4249

cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc commit 84 95 4410 1 294b60ca2199b178772b1e8011c053a25462210c

81d25485bc9aa7e46932b3821658495a10b4badc commit 265 162 4505

48272fa50ab57eaa04787cc6fb0129312e6207c6 commit 265 163 4667

90014f208fb319c17410e385e2f14810e105179a commit 265 162 4830

14af8b410f7e79d015b632c27dd8bf7d725a7fc7 commit 265 163 4992

34e0f0fd3c5c7f62c2a82b95e815b3e0642e26f5 commit 265 161 5155

337ef28e9aaa978b89a1d6209858cdbf6d7d7e94 commit 265 161 5316

bb9e1107f4906b65d716a52c0767a0cfe07486ca commit 265 163 5477

582c20c1aeb954ce801a5ad06f627d0589dbc481 commit 265 161 5640

f6be284a668bfd7f31aaa9fa6d994a8e667c9f35 commit 265 162 5801

9fb0d80a04a0e19cb138f954fa2df6320543e261 commit 265 161 5963

2f1a37dbac10530e163541c30c9aba24043692dc commit 265 164 6124

29d6e40548fd9252a6533334211d00d3ab131164 commit 265 162 6288

b2a8f310064630e93e93c4a540508c9209e0efe2 commit 265 161 6450

6ae2e6870ffc31d82fcd6498a10e3396676a84c6 commit 265 162 6611

890d1b8c37438a5c6137996cb7f50049e31035c9 commit 265 161 6773

a00426d16532ea6f49debdec91c05e5a0cac09e8 commit 265 162 6934

72f86d0428cb77b3c0f8fb294393add720927fb8 commit 264 160 7096

6ae58a8f64de924bd053f27ed00656f0fb6508fb commit 264 163 7256

105ccc35de10ed0552fe7c2a6cb285c2bee41592 commit 264 161 7419

3cc897cdb93c95e50f4f7a9e89cd899edb7191c7 commit 264 163 7580

c6337fa13748fec73b96084907555e2a8eb6d813 commit 264 163 7743

9f14620ce3f96f3e15ccfd02735eb9397e60176c commit 264 162 7906

72162f8bca9d0e169c9423236b3ef7c48f97a4e1 commit 264 162 8068

402486d2c3952cfb89597c2573dc3554bbf3695f commit 264 163 8230

934527f46fae00afccdff17933cd9855bbe1141c commit 270 167 8393

4294c0bb3f99d3d574ef8cbedc9e4cd4c13d7029 commit 284 177 8560

15218d6c8f630fb0fc8338cf3d56d0e2359e185a commit 272 168 8737

7bf045f96e5ff285517179726228d0105310a96d commit 88 98 8905 1 15218d6c8f630fb0fc8338cf3d56d0e2359e185a

e5223642afcdbacf7a566594052c6b1faf6fa788 tag 157 141 9003

12444fb331d53cf63a572c3a088a275f10e5f5f8 tag 33 45 9144 1 e5223642afcdbacf7a566594052c6b1faf6fa788

5488629e97634650c28fc358cc016bd5b3dd2d69 commit 87 95 9189 1 15218d6c8f630fb0fc8338cf3d56d0e2359e185a

8eb755e36f501310ff9a3bdb96f90012bca9899a tree 358 312 9284

0f374b7bd1335ab6fada0e33fb64eedc10327717 tree 39 50 9596

b2658b93124c7ba3a9f65cab045272473e0559b7 tree 32 45 9646 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

f6e5a6ed5fc335cbcdb61eaa65c5bae81cdd5901 tree 32 45 9691 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

a5e8f4daefa3624a31667a67c3c670c619559e47 tree 32 45 9736 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

1c1a6dadb06f998aa677f4208699201e6891d968 tree 32 45 9781 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

5b962ed9b1d62224572d54859d421873607a3fd5 tree 32 47 9826 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

d938e3301c5151be256aeb59e37a13d2d90f8ecf tree 32 45 9873 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

ebed823dd3527b33b258e8fd1e8ce96e20f9af30 tree 32 45 9918 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

721e3b2e4612b31db0ba28919bd4cb35271b71b7 tree 32 45 9963 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

a13e5f10dc80c2a69beb20abcc3dcfa7788ffb75 tree 32 45 10008 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

54c22bd48b7de100dfbb83dc1ef5aa5396a0b146 tree 32 45 10053 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

f2d32b15c52304d18866369a22c5fece5cd0975a tree 32 47 10098 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

ea6bedb45584b58e3d7df077f8cbaa59d365240d tree 32 45 10145 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

fd77b2625589ac42b261a258a503db4bec501a7c tree 32 45 10190 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

48e0b606615a8837c5082b9fb950a8f9fb6f0a86 tree 32 45 10235 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

596e7a144cf423239c138d9a39eefee55888c187 tree 32 45 10280 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

c525d13f262c3be3a172fad2820d179c037b381b tree 32 47 10325 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

e6c181996403a0149340022876942ccf87bdc111 tree 32 45 10372 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

afb50bdd879d981853f7dd9d50126360b5ec8530 tree 32 45 10417 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

fbfba30f53289c896a1c92585e9549dc105c06eb tree 32 47 10462 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

b0e5129ba18c4ecc949da3fc30063fb29ed5baa9 tree 11 22 10509 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

afaaa6c864edcc387fcac32bc0eda32af313a9d0 tree 13 25 10531 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

56e8ce82b809864af21230d51b3dce4d086fd870 tree 37 52 10556 1 8eb755e36f501310ff9a3bdb96f90012bca9899a

252d60a65558bbf5c2e19d58bb881cba56689c33 tree 30 44 10608 2 56e8ce82b809864af21230d51b3dce4d086fd870

8521d18a170a17aa75752efcf20bbfb3a8e8e334 tree 9 19 10652 2 56e8ce82b809864af21230d51b3dce4d086fd870

85a31d67d030228779a8a8eeaeb28f221b4424d4 tree 27 39 10671 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

5b5acbf18e8be07110fd5a7334d98b2b24f09aa8 tree 6 16 10710 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

4a8d1db14dd84f7a94af497fb44cd289001c329e tree 37 49 10726 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

ab5b2170ef6f69c08e54ba77a0f7711db8c63b56 tree 6 16 10775 4 4a8d1db14dd84f7a94af497fb44cd289001c329e

8ce1a59cf0e060aabe40acb117db9653d83027e0 tree 45 58 10791 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

d2f63755aa25ecc4c8edd674f956781c6af8606c tree 45 58 10849 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

37dde031ac13de910cf5021a2890f9be77dc0804 tree 45 58 10907 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

3e7406925e30662e9331100ee404837b01fa833e tree 45 58 10965 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

b7295b510e585bf96e0322d94e253fb9254d7138 tree 45 58 11023 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

05c275b6c70963c2ca9783a8fdb81ff2b5db8e9b tree 45 58 11081 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

f3f5f7f21352984c919e376ec20f70ce46969852 tree 45 58 11139 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

94c5f74f0eeb3c6f085ac2561d599aa62a5d749f tree 45 58 11197 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

0b5d0bb151a018cf63471ab9e116473ab6f43804 tree 45 58 11255 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

f1c29fd5f9e10557fa7516a0e79289336e39b3a6 tree 45 58 11313 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

b9f1e0fe7bc03a9ed1c4330a6458905095618725 tree 45 58 11371 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

c4be8b4684019c19348a941d66b889b8b1188734 tree 45 58 11429 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

4268495652ed034be4da8185869694000e862df1 tree 45 58 11487 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

f461f9a03da9e90ef57314501cc30cd46c72d10c tree 45 60 11545 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

beb308d771f5e8f73b44baefb74a022bb769a520 tree 45 58 11605 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

6225eea651f54f465657b37efebccc731c0e8f4d tree 45 58 11663 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

1d22203185612f1e51378d90211ab78fa6318b54 tree 45 58 11721 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

ef4c1382e6be221159f8678c3b556680d20e6719 tree 45 58 11779 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

e2a8db387448eeca335dc201fee3845fe1e7d501 tree 45 58 11837 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

55a820f3f4c2b59fd6d8252b7c0e8a12edf91215 tree 45 58 11895 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

ea6999d9b92c6299a018384c099a8849949bdbe0 tree 45 58 11953 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

112f038fb52754e11f40c6c8dd7c7ac903c66d98 tree 45 60 12011 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

67dcd064bbc149ba64c56ec4e9d3610047008090 tree 45 58 12071 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

72da4f9d6381d40c35dfa6fc2d16871bff1928ba tree 45 58 12129 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

ebdde7c5c129a808e33c99c2bf9cbcb91e9f7292 tree 7 18 12187 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

d32718c8409dc2674f87e9fc427f728f8f10ccb8 tree 13 24 12205 3 8521d18a170a17aa75752efcf20bbfb3a8e8e334

52e30ae855848a9562f662d6a75af21bdb19cf25 tree 109 113 12229

2fb6591829316819a2d30edec4cf8a19bc26c7da tree 69 79 12342

35d0f0c82099998fa85c970d97860f3514366aae tree 69 79 12421

ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 blob 7 16 12500

b0a2ed7e189cd4be7129878768b552959d9bbe9f blob 197 82 12516

173cc5c2fd9280656570e7b749d6511a01324b99 blob 6 16 12598 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

d4e3444a72148d51c7830b5140aff5a9c482ce56 blob 6 16 12614 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

b05844c5b536b0220cbebae68ebe180cb53bbc86 blob 6 16 12630 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

81761b1d45e283725841f8e07f11cb10a50c17f2 blob 6 17 12646 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

78e6d7d72308ec0ba952d8b0dd7ebc53722bbcae blob 6 17 12663 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

5b0152a88d4dc1630c6fee2e91b244653940054e blob 6 17 12680 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

3c2290be52a2682da185ce6680596d4398295da4 blob 6 17 12697 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

3c4b5abc74577b86adeed493e5f81d4526b5ab8d blob 6 17 12714 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

76d0412934bf4b33068f78ac168904ab2741f093 blob 5 16 12731 1 b0a2ed7e189cd4be7129878768b552959d9bbe9f

d23f377b2e4fe94907dfacaa4787468eb7604226 blob 4 14 12747 2 76d0412934bf4b33068f78ac168904ab2741f093

6609eeb0be99158ecc73b8f37941c0ff2fa862aa blob 4 14 12761 2 76d0412934bf4b33068f78ac168904ab2741f093

1aaf4454b69d1c5195ac3319e5c7edf9f7835230 blob 4 14 12775 2 76d0412934bf4b33068f78ac168904ab2741f093

f23c438753fda8a800ee41d997bd588a135b824e blob 4 14 12789 2 76d0412934bf4b33068f78ac168904ab2741f093

574aa02befdea1cae27dd9f2b409255eafcee18e blob 4 14 12803 2 76d0412934bf4b33068f78ac168904ab2741f093

4e5ab4b811187671fb1ae4f5276934549d207e74 blob 4 14 12817 2 76d0412934bf4b33068f78ac168904ab2741f093

c62d4cc2f359643924c855744e27a48c83df6ddd blob 4 14 12831 2 76d0412934bf4b33068f78ac168904ab2741f093

7f03be83e56c6fabf8defb049e78c5a4796c2dcc blob 4 14 12845 2 76d0412934bf4b33068f78ac168904ab2741f093

4f78b23d44117a779661c6723e76ce6240b1c120 blob 4 15 12859 2 76d0412934bf4b33068f78ac168904ab2741f093

bfa780f1839e77573e7bd6fc65056c5dd150702b blob 14 23 12874

04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb blob 5 14 12897

e9d25acc78c93ae353d489e51a83a5aa4dbd802e blob 8 17 12911

557db03de997c86a4a028e1ebd3a1ceb225be238 blob 12 21 12928

959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee blob 7 16 12949

962800fcb5a09ac25a9f47999adf3581631c5c50 blob 6 15 12965

0ff3bbb9c8bba2291654cd64067fa417ff54c508 blob 51 45 12980

0aa1a36514e4c4e1c60dfa40a5db84ef76773671 blob 6 15 13025

ac30dc23af4233ffbafd666e101843a7c69d72f2 blob 48 43 13040

824bf60739d50a992f974f69eced1771b71763b4 blob 45 42 13083

469c856b4ede84a9b76e1224ebb9e3eb7765848b blob 39 39 13125

90d6b22338325337b564add86d4ca749d541fcdb blob 42 40 13164

97b3d1a5707f8a11fa5fa8bc6c3bd7b3965601fd blob 36 39 13204

8e435da93deb7bff843097ef72c7532c09311cf5 blob 30 36 13243

b83bdb1469471e08189e3040905b8dcbb99bdc53 blob 33 37 13279

08fe19ca4d2f79624f35333157d610811efc1aed blob 27 35 13316

f00c965d8307308469e537302baa73048488f162 blob 21 31 13351

3bb459b831ea471b9cd1cbb7c6d54a74251a711b blob 24 34 13382

06e567b11dfdafeaf7d3edcc89864149383aeab6 blob 14 23 13416

535d2b01d3397c2228490875defc92370602ca46 blob 16 26 13439

07193989308c972f8a2d0f1b3a15c29ea4ac565b blob 18 28 13465

8a1218a1024a212bb3db30becd860315f9f3ac52 blob 10 19 13493

b414108e81e5091fe0974a1858b4d0d22b107f70 blob 12 21 13512

94ebaf900161394059478fd88aec30e59092a1d7 blob 8 17 13533

1191247b6d9a206f6ba3d8ac79e26d041dd86941 blob 4 13 13550

01e79c32a8c99c557f0757da7cb6d65b3414466d blob 6 15 13563

d00491fd7e5bb6fa28c517a0bb32b8b506539d4d blob 2 11 13578

81765ae890f5cc8aa678e98230c88607ac1958c9 blob 7 16 13589

6333d309717a57d69a89f7952e6acba59bc86de6 blob 4 13 13605

a2628c1e0953c4bbb3f2195093dab29f1f7ee77e blob 4 13 13618

a4c59d989df335208fca1468bbe272850ba82a12 blob 5 14 13631

cb2b358e378a985964575f71842b98f4094f5195 blob 48 36 13645

68e537c1f36ebe137b572020c5ff193b1b4abebd blob 34 31 13681

186c6069706c6cd761c5205334899555a97d42bd blob 41 33 13712

d95fb1f45e17d772dac7296bd6de23eaab7eb2ff blob 27 28 13745

f6cd76fa4c4bb36bc0451e6e0b99a3df449b37a8 blob 13 22 13773

c91f38b8b8b157d9af5229d41c504a9838ec80e3 blob 20 25 13795

598372a85c1ecb4a0b6862a4f60a49391ae98ddc blob 9 18 13820

e965047ad7c57865823c7d992b1d046ea66edf78 blob 6 15 13838

non delta: 100 objects

chain length = 1: 37 objects

chain length = 2: 11 objects

chain length = 3: 29 objects

chain length = 4: 1 object

.git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.pack: ok

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.idx

│ .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.mtimes

│ .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.pack

│ .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.rev

│ .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.idx

│ .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.pack

│ .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.rev

│ - Fichiers supprimés :

│ .git/objects/08/6d64c98b0c5e8bdfa45d5adaaf88b357a63695

│ .git/objects/0a/a1a36514e4c4e1c60dfa40a5db84ef76773671

│ .git/objects/25/2d60a65558bbf5c2e19d58bb881cba56689c33

│ .git/objects/2c/3ff5f1bc2a36ab0a6a7092770f3b5bb78fbd76

│ .git/objects/3b/13313747e0530c2ecb29beb4f3fc8b26275615

│ .git/objects/4a/8d1db14dd84f7a94af497fb44cd289001c329e

│ .git/objects/56/e8ce82b809864af21230d51b3dce4d086fd870

│ .git/objects/5b/5acbf18e8be07110fd5a7334d98b2b24f09aa8

│ .git/objects/63/33d309717a57d69a89f7952e6acba59bc86de6

│ .git/objects/66/523f6049660c6e6bbb05f788527f7090847d06

│ .git/objects/81/765ae890f5cc8aa678e98230c88607ac1958c9

│ .git/objects/85/21d18a170a17aa75752efcf20bbfb3a8e8e334

│ .git/objects/85/56b0fb978d4a186075062da7ef84cdfc0a9ddc

│ .git/objects/85/a31d67d030228779a8a8eeaeb28f221b4424d4

│ .git/objects/95/9dc3b40ced75dbc1c9b12026e0f9ec35eb59ee

│ .git/objects/a2/628c1e0953c4bbb3f2195093dab29f1f7ee77e

│ .git/objects/a4/48caa799795b0749a98e0ddf00aede8bd8096d

│ .git/objects/a4/c59d989df335208fca1468bbe272850ba82a12

│ .git/objects/a8/78d5e42505ca255a10222aa1df2f971eff0a11

│ .git/objects/ac/b0cedff08cfb3ffc5eb546280a05d38c616a26

│ .git/objects/af/aaa6c864edcc387fcac32bc0eda32af313a9d0

│ .git/objects/b0/e5129ba18c4ecc949da3fc30063fb29ed5baa9

│ .git/objects/bf/a780f1839e77573e7bd6fc65056c5dd150702b

│ .git/objects/cf/5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc

│ .git/objects/ef/71e06a6d2cbd2975cdb942d6ddb89238e6f938

│ .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.idx

│ .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.pack

│ .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.rev

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.idx

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.mtimes

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.pack

│ .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.rev

│ .git/refs/heads/adopt

│ .git/refs/heads/main

│ .git/refs/heads/manual

│ .git/refs/heads/recovered

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Update find.txt

│ +seq 20

│ @@ -923,6 +923,7 @@

│ +100644 0ff3bbb9c8bba2291654cd64067fa417ff54c508 0 seq.txt

│ @@ -934,7 +935,10 @@

│ -81d25485bc9aa7e46932b3821658495a10b4badc refs/heads/main

│ +cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc refs/heads/adopt

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc refs/heads/main

│ +a448caa799795b0749a98e0ddf00aede8bd8096d refs/heads/manual

│ +714e5b90402aeee2e721c60dab96845bb3d85580 refs/heads/recovered

│ @@ -984,9 +988,29 @@

│ +66523f6049660c6e6bbb05f788527f7090847d06 33263477ec0317978325b8cdeb7da83ee80ff12f lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584403 +0100 commit: seq 1

│ +33263477ec0317978325b8cdeb7da83ee80ff12f faea5dd3d6e0855fb5a46e7435634cdc4eb21b9b lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584404 +0100 commit: seq 2

│ +faea5dd3d6e0855fb5a46e7435634cdc4eb21b9b 6c61a8c1509d1c859a6b8d0da7da64a252571199 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584404 +0100 commit: seq 3

│ +6c61a8c1509d1c859a6b8d0da7da64a252571199 ecbb0582a37564c50f0744ad68810a8f013c7795 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584405 +0100 commit: seq 4

│ +ecbb0582a37564c50f0744ad68810a8f013c7795 5a0cefa95a231cb3809164fe14f35150d8f0fd27 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584406 +0100 commit: seq 5

│ +5a0cefa95a231cb3809164fe14f35150d8f0fd27 81a1bb1c527eabc5a69e7ae1d06aeb7c718d80a5 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584406 +0100 commit: seq 6

│ +81a1bb1c527eabc5a69e7ae1d06aeb7c718d80a5 71fe80a78a835f8449d8f199ea228e14c1f73350 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584407 +0100 commit: seq 7

│ +71fe80a78a835f8449d8f199ea228e14c1f73350 1e575d17238f3dbf49bc712c6d89b3762dfa138d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584407 +0100 commit: seq 8

│ +1e575d17238f3dbf49bc712c6d89b3762dfa138d 2e5bb7e09aab0f7c90c469e5ce0921afbc147a5c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584407 +0100 commit: seq 9

│ +2e5bb7e09aab0f7c90c469e5ce0921afbc147a5c e73631f2cd17c1e832dea67fda76617a7faff36a lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584408 +0100 commit: seq 10

│ +e73631f2cd17c1e832dea67fda76617a7faff36a 8d5527f0c37fbc98aead7883ac674f88dd59e2fc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584408 +0100 commit: seq 11

│ +8d5527f0c37fbc98aead7883ac674f88dd59e2fc 5a907362e97a64179f11cee67c616e4ca04b99f7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584409 +0100 commit: seq 12

│ +5a907362e97a64179f11cee67c616e4ca04b99f7 27615b5656415f5f1215a17023c74c5387b9e854 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584410 +0100 commit: seq 13

│ +27615b5656415f5f1215a17023c74c5387b9e854 f47a631834d2147fcade9838233a49cae621ceb1 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584410 +0100 commit: seq 14

│ +f47a631834d2147fcade9838233a49cae621ceb1 52a3edf2c88fce965fa66d777a894724ca26367b lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584411 +0100 commit: seq 15

│ +52a3edf2c88fce965fa66d777a894724ca26367b c225faa3902767a3b4a1754b3a1ea1c7350a056d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584412 +0100 commit: seq 16

│ +c225faa3902767a3b4a1754b3a1ea1c7350a056d 88514dabfc5c9c88532158fcebbad94499e16a11 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584412 +0100 commit: seq 17

│ +88514dabfc5c9c88532158fcebbad94499e16a11 bd703ab7348f29132d34f5c68441a75ee1c304d7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584413 +0100 commit: seq 18

│ +bd703ab7348f29132d34f5c68441a75ee1c304d7 dc83a86552a2be669a09455d1804029682740de5 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584414 +0100 commit: seq 19

│ +dc83a86552a2be669a09455d1804029682740de5 714e5b90402aeee2e721c60dab96845bb3d85580 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584414 +0100 commit: seq 20

│ -0000000000000000000000000000000000000000 cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ +0000000000000000000000000000000000000000 cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ @@ -1024,233 +1048,76 @@

│ -0000000000000000000000000000000000000000 a448caa799795b0749a98e0ddf00aede8bd8096d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ +0000000000000000000000000000000000000000 a448caa799795b0749a98e0ddf00aede8bd8096d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ -=== FILE: .git/objects/08/6d64c98b0c5e8bdfa45d5adaaf88b357a63695 \[type: commit | size: 268\] ===

│ -tree 4a8d1db14dd84f7a94af497fb44cd289001c329e

│ -parent 81d25485bc9aa7e46932b3821658495a10b4badc

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100

│ -Root commit

│ -=== FILE: .git/objects/0a/a1a36514e4c4e1c60dfa40a5db84ef76773671 \[type: blob | size: 6\] ===

│ -THREE

│ -=== FILE: .git/objects/25/2d60a65558bbf5c2e19d58bb881cba56689c33 \[type: tree | size: 249\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ -=== FILE: .git/objects/2c/3ff5f1bc2a36ab0a6a7092770f3b5bb78fbd76 \[type: tag | size: 157\] ===

│ -object 086d64c98b0c5e8bdfa45d5adaaf88b357a63695

│ -type commit

│ -tag keepR

│ -tagger lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582493 +0100

│ -Keep R

│ -=== FILE: .git/objects/3b/13313747e0530c2ecb29beb4f3fc8b26275615 \[type: commit | size: 269\] ===

│ -tree 56e8ce82b809864af21230d51b3dce4d086fd870

│ -parent acb0cedff08cfb3ffc5eb546280a05d38c616a26

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583452 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583452 +0100

│ -Add find.txt

│ -=== FILE: .git/objects/4a/8d1db14dd84f7a94af497fb44cd289001c329e \[type: tree | size: 210\] ===

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob a4c59d989df335208fca1468bbe272850ba82a12 root.txt

│ -=== FILE: .git/objects/56/e8ce82b809864af21230d51b3dce4d086fd870 \[type: tree | size: 285\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob 81765ae890f5cc8aa678e98230c88607ac1958c9 find.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ -=== FILE: .git/objects/5b/5acbf18e8be07110fd5a7334d98b2b24f09aa8 \[type: tree | size: 211\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -=== FILE: .git/objects/63/33d309717a57d69a89f7952e6acba59bc86de6 \[type: blob | size: 4\] ===

│ -TWO

│ -=== FILE: .git/objects/66/523f6049660c6e6bbb05f788527f7090847d06 \[type: commit | size: 272\] ===

│ -tree afaaa6c864edcc387fcac32bc0eda32af313a9d0

│ -parent 3b13313747e0530c2ecb29beb4f3fc8b26275615

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583479 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583479 +0100

│ -Update find.txt

│ -=== FILE: .git/objects/81/765ae890f5cc8aa678e98230c88607ac1958c9 \[type: blob | size: 7\] ===

│ -FINDME

│ -=== FILE: .git/objects/85/21d18a170a17aa75752efcf20bbfb3a8e8e334 \[type: tree | size: 249\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ -=== FILE: .git/objects/85/56b0fb978d4a186075062da7ef84cdfc0a9ddc \[type: commit | size: 265\] ===

│ -tree 252d60a65558bbf5c2e19d58bb881cba56689c33

│ -parent a878d5e42505ca255a10222aa1df2f971eff0a11

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ -Travel 2

│ -=== FILE: .git/objects/85/a31d67d030228779a8a8eeaeb28f221b4424d4 \[type: tree | size: 249\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob a2628c1e0953c4bbb3f2195093dab29f1f7ee77e travel.txt

│ -=== FILE: .git/objects/95/9dc3b40ced75dbc1c9b12026e0f9ec35eb59ee \[type: blob | size: 7\] ===

│ -Manual

│ -=== FILE: .git/objects/a2/628c1e0953c4bbb3f2195093dab29f1f7ee77e \[type: blob | size: 4\] ===

│ -ONE

│ -=== FILE: .git/objects/a4/48caa799795b0749a98e0ddf00aede8bd8096d \[type: commit | size: 220\] ===

│ -tree b0e5129ba18c4ecc949da3fc30063fb29ed5baa9

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584269 +0100

│ -Manual root

│ -=== FILE: .git/objects/a4/c59d989df335208fca1468bbe272850ba82a12 \[type: blob | size: 5\] ===

│ -ROOT

│ -=== FILE: .git/objects/a8/78d5e42505ca255a10222aa1df2f971eff0a11 \[type: commit | size: 265\] ===

│ -tree 85a31d67d030228779a8a8eeaeb28f221b4424d4

│ -parent 81d25485bc9aa7e46932b3821658495a10b4badc

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583088 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583088 +0100

│ -Travel 1

│ -=== FILE: .git/objects/ac/b0cedff08cfb3ffc5eb546280a05d38c616a26 \[type: commit | size: 265\] ===

│ -tree 8521d18a170a17aa75752efcf20bbfb3a8e8e334

│ -parent 8556b0fb978d4a186075062da7ef84cdfc0a9ddc

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796583089 +0100

│ -Travel 3

│ -=== FILE: .git/objects/af/aaa6c864edcc387fcac32bc0eda32af313a9d0 \[type: tree | size: 285\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ -=== FILE: .git/objects/b0/e5129ba18c4ecc949da3fc30063fb29ed5baa9 \[type: tree | size: 323\] ===

│ -100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ -100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ -100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ -100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ -100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ -100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ -100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ -040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ -100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ -=== FILE: .git/objects/bf/a780f1839e77573e7bd6fc65056c5dd150702b \[type: blob | size: 14\] ===

│ -FINDME

│ -CHANGE

│ -=== FILE: .git/objects/cf/5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc \[type: commit | size: 221\] ===

│ -tree 5b5acbf18e8be07110fd5a7334d98b2b24f09aa8

│ -author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ -committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796582697 +0100

│ -Adopt orphan

│ -=== FILE: .git/objects/ef/71e06a6d2cbd2975cdb942d6ddb89238e6f938 \[type: blob | size: 7\] ===

│ -ORPHAN

│ +66523f6049660c6e6bbb05f788527f7090847d06 33263477ec0317978325b8cdeb7da83ee80ff12f lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584403 +0100 commit: seq 1

│ +33263477ec0317978325b8cdeb7da83ee80ff12f faea5dd3d6e0855fb5a46e7435634cdc4eb21b9b lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584404 +0100 commit: seq 2

│ +faea5dd3d6e0855fb5a46e7435634cdc4eb21b9b 6c61a8c1509d1c859a6b8d0da7da64a252571199 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584404 +0100 commit: seq 3

│ +6c61a8c1509d1c859a6b8d0da7da64a252571199 ecbb0582a37564c50f0744ad68810a8f013c7795 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584405 +0100 commit: seq 4

│ +ecbb0582a37564c50f0744ad68810a8f013c7795 5a0cefa95a231cb3809164fe14f35150d8f0fd27 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584406 +0100 commit: seq 5

│ +5a0cefa95a231cb3809164fe14f35150d8f0fd27 81a1bb1c527eabc5a69e7ae1d06aeb7c718d80a5 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584406 +0100 commit: seq 6

│ +81a1bb1c527eabc5a69e7ae1d06aeb7c718d80a5 71fe80a78a835f8449d8f199ea228e14c1f73350 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584407 +0100 commit: seq 7

│ +71fe80a78a835f8449d8f199ea228e14c1f73350 1e575d17238f3dbf49bc712c6d89b3762dfa138d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584407 +0100 commit: seq 8

│ +1e575d17238f3dbf49bc712c6d89b3762dfa138d 2e5bb7e09aab0f7c90c469e5ce0921afbc147a5c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584407 +0100 commit: seq 9

│ +2e5bb7e09aab0f7c90c469e5ce0921afbc147a5c e73631f2cd17c1e832dea67fda76617a7faff36a lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584408 +0100 commit: seq 10

│ +e73631f2cd17c1e832dea67fda76617a7faff36a 8d5527f0c37fbc98aead7883ac674f88dd59e2fc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584408 +0100 commit: seq 11

│ +8d5527f0c37fbc98aead7883ac674f88dd59e2fc 5a907362e97a64179f11cee67c616e4ca04b99f7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584409 +0100 commit: seq 12

│ +5a907362e97a64179f11cee67c616e4ca04b99f7 27615b5656415f5f1215a17023c74c5387b9e854 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584410 +0100 commit: seq 13

│ +27615b5656415f5f1215a17023c74c5387b9e854 f47a631834d2147fcade9838233a49cae621ceb1 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584410 +0100 commit: seq 14

│ +f47a631834d2147fcade9838233a49cae621ceb1 52a3edf2c88fce965fa66d777a894724ca26367b lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584411 +0100 commit: seq 15

│ +52a3edf2c88fce965fa66d777a894724ca26367b c225faa3902767a3b4a1754b3a1ea1c7350a056d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584412 +0100 commit: seq 16

│ +c225faa3902767a3b4a1754b3a1ea1c7350a056d 88514dabfc5c9c88532158fcebbad94499e16a11 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584412 +0100 commit: seq 17

│ +88514dabfc5c9c88532158fcebbad94499e16a11 bd703ab7348f29132d34f5c68441a75ee1c304d7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584413 +0100 commit: seq 18

│ +bd703ab7348f29132d34f5c68441a75ee1c304d7 dc83a86552a2be669a09455d1804029682740de5 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584414 +0100 commit: seq 19

│ +dc83a86552a2be669a09455d1804029682740de5 714e5b90402aeee2e721c60dab96845bb3d85580 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584414 +0100 commit: seq 20

│ -CGPH^A^A^D^@OIDF^@^@^@^@^@^@^@DOIDL^@^@^@^@^@^@^DDCDAT^@^@^@^@^@^@^FM-^HGDA2^@^@^@^@^@^@

│ -M-^\\^@^@^@^@^@^@^@^@^@^@^K^P^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^A^@^@^@^A^@^@^@^A^@^@^@^A^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^D^@^@^@^E^@^@^@^E^@^@^@^E^@^@^@^E^@^@^@^F^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^G^@^@^@^H^@^@^@^H^@^@^@^H^@^@^@^H^@^@^@ ^@^@^@ ^@^@^@

│ -^@^@^@

│ -^@^@^@

│ -^@^@^@

│ -^@^@^@

│ -^@^@^@

│ -^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^L^@^@^@^L^@^@^@^L^@^@^@^L^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^Q^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^S^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^T^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^X^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^Z^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\[^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\\^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^P\\M-L5M-^^PM-m^ERM-\~|\*lM-2M-^EM-BM-\>M-d^UM-^R^TM-/M-^KA^O\~yM-P^UM-62M-B}M-XM-?}rZ^?M-G)K\`M-J\!M-^YM-1xw+^^M-^@^QM-@SM-"Tb\!^L)M-VM-d^EHM-}M-^RRM-\&S34\!^\]^@M-SM-+^S^Qd/^Z7M-\[M-,^PS^N^V5AM-C^LM-^ZM-:$^D6M-^RM-\\3\~M-rM-^NM-^ZM-\*M-^WM-^KM-^IM-\!M-V M-^XXM-MM-?m}\~M-^T4M-\`M-pM-}\<\\^?bM-BM-(+M-^UM-h^UM-3M-\`d.\&M-u\<M-HM-^WM-MM-9\<M-^UM-e^OOzM-^^M-^IM-MM-^IM-^^M-\[qM-^QM-G@$M-^FM-RM-CM-^U,M-{M-^IY|%sM-\\5TM-;M-si\_BM-^TM-@M-;?M-^YM-SM-UtM-oM-^LM-\>M-\\M-^^LM-TM-A=p)H'/M-%

│ -M-5\~M-\*^Dx|M-FM-{^A)1.b^GM-FTM-^HbM-^^M-^WcFPM-BM-^OM-CXM-L^AkM-UM-3M-\]-iX, M-AM-.M-9TM-NM-^@^ZZM-Pob}^EM-^IM-\[M-DM-^AjM-bM-fM-^G^OM-|1M-X/M-MdM-^XM-\!^N3M-^VgjM-^DM-FjM-eM-^JM-^OdM-^M-^RKM-PSM-r\~M-P^FVM-pM-{e^HM-{r^V/M-^KM-JM-^\]^N^VM-^\\M-^T\#\#k\>M-wM-DM-^OM-^WM-$M-arM-xm^D(M-KwM-3M-@M-xM-{)CM-^SM--M-W M-^R^?M-8{M-pEM-yn\_M-rM-^EQqyrb(M-P^PS^PM-)mM-^AM-RTM-^EM-\<M-^ZM-'M-di2M-3M-^B^VXIZ^PM-4M-:M-\\M-^I^M^\[M-^L7CM-^J\\a7M-^YlM-7M-u^@IM-c^P5M-IM-^P^AO M-^OM-3^YM-At^PM-cM-^EM-bM-qH^PM-a^E^WM-^ZM-^SE'M-toM-.^@M-/M-LM-\_M-qy3M-MM-^XUM-;M-a^T^\\M-^\_^Tb^LM-cM-yo\>^UM-LM-}^Bs^M-99\~\`^WlM-^\_M-0M-X

│ -^DM- M-aM-^\\M-18M-yTM-z-M-v2^ECM-baM- ^D\&M-Qe2M-joIM-^M-=M-lM-^QM-@^Z^LM-, M-hM-2M-(M-s^P^FF0M-i\>M-^SM-DM-%@PM-^LM-^R M-\`M-oM-bM-;M-^^^Q^GM-tM-^PkeM-W^VM-%,^GgM- M-OM-\`tM-^FM-JM-F3^?M-\!7HM-\~M-G;M-^V^HI^GU^\*M-^NM-6M-X^SM-vM-\>(JfM-^KM-}^?1M-\*M-)M-zmM-^YJM-^Nf|M-^\_5M-bM-(M-\[8tHM-nM-J3\]M-B^AM-\~M-cM-^D\_M-aM-gM-U^A^@^@^@^Np^@^@^@^@^@^@,k^UM-+^H7M-\]M-\`1M-,^SM-^M-^Q^LM-u^B^Z(M-^PM-yM-\>wM-\\^H^D^@^@^@^Ep^@^@^@^@^@^@hk^UM-+^RM-\>M-3^HM-WqM-uM-hM-w;DM-:M-oM-7J^B+M-7iM-% ^@^@^@^Pp^@^@^@^@^@^@4k^UM-+

│ +CGPH^A^A^D^@OIDF^@^@^@^@^@^@^@DOIDL^@^@^@^@^@^@^DDCDAT^@^@^@^@^@^@^HM-$GDA2^@^@^@^@^@^@^PM-^D^@^@^@^@^@^@^@^@^@^@^Qd^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^@^A^@^@^@^A^@^@^@^A^@^@^@^A^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^B^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^C^@^@^@^D^@^@^@^D^@^@^@^F^@^@^@^F^@^@^@^F^@^@^@^F^@^@^@^F^@^@^@^G^@^@^@^H^@^@^@^H^@^@^@^H^@^@^@^H^@^@^@

│ +^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^K^@^@^@^L^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^M^@^@^@^N^@^@^@^N^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^O^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^P^@^@^@^Q^@^@^@^Q^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^R^@^@^@^S^@^@^@^S^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^U^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^V^@^@^@^X^@^@^@^X^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^Y^@^@^@^\[^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^\]^@^@^@^^^@^@^@^^^@^@^@^^^@^@^@^^^@^@^@^^^@^@^@^^^@^@^@ ^@^@^@ ^@^@^@ ^@^@^@ ^@^@^@\!^@^@^@\!^@^@^@\!^@^@^@"^@^@^@\#^@^@^@\#^@^@^@\#^@^@^@\#^@^@^@$^@^@^@$^@^@^@$^@^@^@%^@^@^@%^@^@^@%^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@&^@^@^@(^@^@^@)^@^@^@)^@^@^@)^@^@^@)^@^@^@\*^@^@^@\*^@^@^@\*^@^@^@\*^@^@^@+^@^@^@+^@^@^@+^@^@^@+^@^@^@,^@^@^@,^@^@^@,^@^@^@,^@^@^@,^@^@^@,^@^@^@-^@^@^@-^@^@^@-^@^@^@-^@^@^@-^@^@^@-^@^@^@-^@^@^@-^@^@^@-^@^@^@.^@^@^@.^@^@^@/^@^@^@/^@^@^@/^@^@^@/^@^@^@/^@^@^@0^@^@^@0^@^@^@0^@^@^@0^@^@^@1^@^@^@1^@^@^@1^@^@^@1^@^@^@1^@^@^@1^@^@^@1^@^@^@1^@^@^@1^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@2^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@3^@^@^@4^@^@^@4^@^@^@4^@^@^@4^@^@^@4^@^@^@5^@^@^@5^@^@^@5^@^@^@5^@^@^@5^@^@^@5^@^@^@5^@^@^@5^@^@^@6^@^@^@6^@^@^@7^@^@^@7^@^@^@7^@^@^@7^@^@^@8^@^@^@8^@^@^@8^@^@^@8^@^@^@8^@^@^@8^P\\M-L5M-^^PM-m^ERM-\~|\*lM-2M-^EM-BM-\>M-d^UM-^R^TM-/M-^KA^O\~yM-P^UM-62M-B}M-XM-?}rZ^?M-G^^W\]^W\#M-^O=M-?IM-\<q,mM-^IM-3v-M-z^SM-^M'a\[VVA\_\_^R^UM-\!p\#M-GLSM-^GM-9M-hT)K\`M-J\!M-^YM-1xw+^^M-^@^QM-@SM-"Tb\!^L)M-VM-d^EHM-}M-^RRM-\&S34\!^\]^@M-SM-+^S^Qd.\[M-7M-\`M-^ZM-+^O|M-^PM-DiM-eM-N \!M-/M-\<^Tz\\/^Z7M-\[M-,^PS^N^V5AM-C^LM-^ZM-:$^D6M-^RM-\\3&4wM-l^C^WM-^WM-^C%M-8M-MM-k}M-(\>M-h^OM-q/3\~M-rM-^NM-^ZM-\*M-^WM-^KM-^IM-\!M-V M-^XXM-MM-?m}\~M-^T4M-\`M-pM-}\<\\^?bM-BM-(+M-^UM-h^UM-3M-\`d.\&M-u;^S17GM-\`S^L.M-K)M-\>M-4M-sM-|M-^K&'V^U\<M-HM-^WM-MM-9\<M-^UM-e^OOzM-^^M-^IM-MM-^IM-^^M-\[qM-^QM-G@$M-^FM-RM-CM-^U,M-{M-^IY|%sM-\\5TM-;M-si\_BM-^TM-@M-;?M-^YM-SM-UtM-oM-^LM-\>M-\\M-^^LM-TM-A=p)H'/M-%

│ +M-5\~M-\*^Dx|M-FM-{^A)1.b^GM-FRM-\#M-mM-rM-HM-^OM-NM-^V\_M-\&mwzM-^IG$M-J&6{TM-^HbM-^^M-^WcFPM-BM-^OM-CXM-L^AkM-UM-3M-\]-iX, M-AM-.M-9TM-NM-^@^ZZM-Pob}^EM-^IM-\[M-DM-^AZ^LM-oM-)Z\#^\\M-3M-^@M-^QdM-\~^TM-sQPM-XM-pM-}'ZM-^PsbM-izd^WM-^\_^QM-NM-f|anLM- KM-^YM-wfR?\`If^LnkM-;^EM-wM-^HR^?pM-^PM-^D}^FjM-bM-fM-^G^OM-|1M-X/M-MdM-^XM-\!^N3M-^VgjM-^DM-FjM-eM-^JM-^OdM-^M-^RKM-PSM-r\~M-P^FVM-pM-{e^HM-{laM-(M-APM-^\]^\\M-^EM-^ZkM-^M^MM-'M-ZdM-"RW^QM-^YqN\[M-^P@\*M-nM-bM-g\!M-F^MM-+M-^VM-^D\[M-3M-XUM-^@qM-\~M-^@M-'M-^JM-^C\_M-^DIM-XM-qM-^YM-j"M-^N^TM-AM-w3Pr^V/M-^KM-JM-^\]^N^VM-^\\M-^T\#\#k\>M-wM-DM-^OM-^WM-$M-arM-xm^D(M-KwM-3M-@M-xM-{)CM-^SM--M-W M-^R^?M-8{M-pEM-yn\_M-rM-^EQqyrb(M-P^PS^PM-)mM-^AM-\!M-;^\\R\~M-+M-EM-\&M-^^zM-aM-PjM-k|qM-^MM-^@M-%M-^AM-RTM-^EM-\<M-^ZM-'M-di2M-3M-^B^VXIZ^PM-4M-:M-\\M-^EVM-0M-{M-^WM-^MJ^X\`u^F-M-'M-oM-^DM-MM-|

│ +M-^\]M-\\M-^HQMM-+M-|\\M-^\\M-^HS\!XM-|M-kM-:M-YDM-^YM-aj^QM-^I^M^\[M-^L7CM-^J\\a7M-^YlM-7M-u^@IM-c^P5M-IM-^MU'M-pM-C^?M-\<M-^XM-.M--xM-^CM-,gOM-^HM-\]YM-bM-|M-^P^AO M-^OM-3^YM-At^PM-cM-^EM-bM-qH^PM-a^E^WM-^ZM-^SE'M-toM-.^@M-/M-LM-\_M-qy3M-MM-^XUM-;M-a^T^\\M-^\_^Tb^LM-cM-yo\>^UM-LM-}^Bs^M-99\~\`^WlM-^\_M-0M-X

│ +^DM- M-aM-^\\M-18M-yTM-z-M-v2^ECM-baM- ^D\&M-Qe2M-joIM-^M-=M-lM-^QM-@^Z^LM-, M-hM-$HM-JM-'M-^Yy\[^GIM-)M-^N^MM-\_^@M-.M-^M-^KM-X mM-(xM-UM-d%^EM-J%Z^P"\*M-\!M-\_/M-^W^^M-^?

│ +^QM-,M-0M-NM-\_M-pM-^LM-{?M-|^M-5F(

│ +^EM-SM-^Laj\&M-2M-(M-s^P^FF0M-i\>M-^SM-DM-%@PM-^LM-^R M-\`M-oM-bM-;M-^^^Q^GM-tM-^PkeM-W^VM-%,^GgM- M-OM-\`tM-^FM-JM-=p:M-74M-^O)^S-4M-uM-FM-^DAM-'^M-aM-C^DM-WM-B%M-zM-\#M-^P'gM-\#M-4M-\!uK:^^M-\!M-G5

│ +^EmM-F3^?M-\!7HM-\~M-G;M-^V^HI^GU^\*M-^NM-6M-X^SM-O^M-\~\>?/M-y,M-9^AM-iM-?M-\*M-oM-.M-8 \[^MM-|M-\\M-^CM-(eRM-"M-\>fM-^Z E\]^X^D^BM-^VM-^Bt^MM-eM-g61M-rM-M^WM-AM-h2M-^M-&^?M-Zvaz^?M-/M-sjM-lM-;^EM-^BM-\#udM-E^O^GDM--hM-^A

│ +M-^O^A\<wM-^UM-tzc^X4M-R^T^?M-JM-^M-^X8\#:IM-JM-f\!M-NM-1M-vM-\>(JfM-^KM-}^?1M-\*M-)M-zmM-^YJM-^Nf|M-^\_5M-zM-j\]M-SM-VM-\`M-^E\_M-5M-$nt5cLM-\\NM-2^\[M-^\[M-bM-(M-\[8tHM-nM-J3\]M-B^AM-\~M-cM-^D\_M-aM-gM-U^A^@^@^@^Wp^@^@^@^@^@^@,k^UM-+^H7M-\]M-\`1M-,^SM-^M-^Q^LM-u^B^Z(M-^PM-yM-\>wM-\\^H^D^@^@^@ p^@^@^@^@^@^@hk^UM-+^RM-jkM-mM-4UM-^DM-5M-^N=}M-pwM-xM-KM-\*YM-Se$^M^@^@^@^Zp^@^@^@^@^@^@M-(k^UM-3M-WM-Y8M-c0^\\QQM-\>%jM-kYM-cz^SM-RM-Y^OM-^NM-O^@^@^@^Tp^@^@^@^@^@^@M-\<k^UM-3M-ZM-\>M-3^HM-WqM-uM-hM-w;DM-:M-oM-7J^B+M-7iM-% ^@^@^@^\\p^@^@^@^@^@^@4k^UM-+

│ -dXM-^PPM-^UaM-^G%^@^@^@^Mp^@^@^@^@^@^@Hk^UM-+^MM-qM-BM-^\_M-UM-yM-a^EWM-zu^VM- M-gM-^RM-^I3n9M-3M-&^@^@^@^Wp^@^@^@^@^@^@Pk^UM-+^NM-7)\[Q^NX\[M-yn^C"M-YN%?M-9%Mq8^@^@^@^Fp^@^@^@^@^@^@dk^UM-+^Q\>t^FM-^R^0f.M-^S1^P^NM-d^DM-^C{^AM-zM-^C\>^@^@^@^Lp^@^@^@^@^@^@\`k^UM-+^QUM-( M-sM-tM-BM-5M-^\_M-VM-X%+|^NM-^J^RM-mM-y^R^U^@^@^@^Vp^@^@^@^@^@^@ k^UM-+^GrM-ZOM-^\]cM-^AM-T^L5M-\_M-\&M-|-^VM-^G^\[M-^?^Y(M-:^@^@^@^Op^@^@^@^@^@^@^Xk^UM-+^EM-S'^XM-H@M-^\]M-BgOM-^GM-iM-|B^?rM-^OM-^O^PM-LM-8^@^@^@^Qp^@^@^@^@^@^@^Lk^UM-($M-^LM-aM-%M-^\\M-pM-\`\`M-\*M-\>@M-,M-1^WM-\[M-^VSM-X0'M-\`^@^@^@^Ap^@^@^@^@^@^@lk^UM-+^S5M-PM-pM-H M-^YM-^YM-^OM-(\\M-^W^MM-^WM-^F^O5^T6jM-.p^@^@^@p^@^@^@^@^@^@^Dk^UM-^\\yM-sM-uM-wM-r^SRM-^XLM-^QM-^^7nM-B^OpM-NFM-^VM-^XR^@^@^@^Zp^@^@^@^@^@^@\\k^UM-+^PBhIVRM-m^CKM-dM-ZM-^AM-^EM-^FM-^VM-^T^@^NM-^F-M-q^@^@^@^Yp^@^@^@^@^@^@Dk^UM-+^LM-oL^SM-^BM-fM-\>"^QYM-xgM-^L;UfM-^@M-R^Ng^Y^@^@^@^\[p^@^@^@^@^@^@(k^UM-+^HgM-\\M-PdM-;M-AIM-:dM-EnM-DM-iM-Sa^@G^@M-^@M-^P^@^@^@^Up^@^@^@^@^@^@^Tk^UM-+^E^\]" 1M-^Ea/^^Q7M-^MM-^P\!^ZM-7M-^OM-&1M-^KT^@^@^@^@p^@^@^@^@^@^@0k^UM-+ /M-6Y^X)1h^YM-"M-S^NM-^M-DM-OM-^J^YM-\<\&M-GM-Z^@^@^@^Kp^@^@^@^@^@^@^Hk^UM-\!M-'M-+\[\!pM-ooiM-@M-^NTM-:wM- M-wq^\]M-8M-F;V^@^@^@^Tp^@^@^@^@^@^@tk^UM-+^TM-taM-yM- =M-)M-i^NM-us^TP^\\M-C^LM-TlrM-Q^L^@^@^@^Xp^@^@^@^@^@^@\<k^UM-+^KM-RM-v7UM-\*%M-lM-DM-HM-mM-VtM-yVx^\\jM-x\`l^@^@^@

│ -p^@^@^@^@^@^@pk^UM-+^SM-kM-\]M-gM-EM-A)M-(^HM-c\<M-^YM-BM-?M-^\\M-\<M-9^^M-^\_rM-^R^@^@^@ p^@^@^@^@^@^@^Pk^UM-(M-z^Q/^CM-^OM-5'TM-a^\_@M-FM-HM-\]|zM-I^CM-FmM-^X^@^@^@^Hp^@^@^@^@^@^@^\\k^UM-+^F^K\]^KM-1QM- ^XM-OcG^ZM-9M-a^VG:M-6M-t8^D^@^@^@^Cp^@^@^@^@^@^@Lk^UM-+^Nb%M-nM-\&QM-uOFVWM-3\~M-\~M-\<M-Ls^\\^NM-^OM^@^@^@^Bp^@^@^@^@^@^@8k^UM-+

│ -M-DM-\>M-^KFM-^D^AM-^\\^Y4M-^JM-^T^\]fM-8M-^IM-8M-1^XM-^G4^@^@^@^Sp^@^@^@^@^@^@@k^UM-+^L^EM-BuM-6M-G cM-BM-JM-^WM-^CM-(M-}M-8^\_M-rM-5M-\[M-^NM-^\[^@^@^@^\\p^@^@^@^@^@^@Xk^UM-+^PM-jiM-^YM-YM-9,bM-^YM- ^X8L M-^ZM-^HIM-^TM-^\[M-\[M-\`^@^@^@^Gp^@^@^@^@^@^@$k^UM-+^GM-^TM-EM-wO^NM-k\<o^HZM-BV^\]YM-^ZM-&\*\]tM-^\_^@^@^@^Dp^@^@^@^@^@^@Tk^UM-+^O^@^@^@^C^@^@^@^H^@^@^@^C^@^@^@^E^@^@^@^F^@^@^@^H^@^@^@^G^@^@^@^A^@^@^@^A^@^@^@^@^@^@^@^H^@^@^@^@^@^@^@^G^@^@^@^E^@^@^@^B^@^@^@^@^@^@^@^C^@^@^@^@^@^@^@ ^@^@^@^D^@^@^@ ^@^@^@^@^@^@^@^A^@^@^@^E^@^@^@^D^@^@^@^D^@^@^@^F^@^@^@^B^@^@^@^FM-ZRM-\<\~\_"S^FtM-VM-u3^TS^@"M-\>M-tM-\`^C

│ +dXM-^PPM-^UaM-^G%^@^@^@^Vp^@^@^@^@^@^@Hk^UM-+^MM-}wM-2bUM-^IM-,BM-2aM-"XM-%^CM-\[KM-lP^Z|^@^@^@^Bp^@^@^@^@^@^@M-,k^UM-3M-WM-qM-BM-^\_M-UM-yM-a^EWM-zu^VM- M-gM-^RM-^I3n9M-3M-&^@^@^@'p^@^@^@^@^@^@Pk^UM-+^NM-{M-{M-\#^OS(M-^\\M-^Ij^\\M-^RX^M-^UIM-\\^P\\^FM-k^@^@^@^Up^@^@^@^@^@^@M-^Lk^UM-3M-SM-7)\[Q^NX\[M-yn^C"M-YN%?M-9%Mq8^@^@^@

│ +p^@^@^@^@^@^@dk^UM-+^Q\>t^FM-^R^0f.M-^S1^P^NM-d^DM-^C{^AM-zM-^C\>^@^@^@^Rp^@^@^@^@^@^@\`k^UM-+^QVM-hM-NM-^BM-8 M-^FJM-r^R0M-U^\[=M-NM^HoM-Xp^@^@^@+p^@^@^@^@^@^@M-^Dk^UM-0^\\UM-( M-sM-tM-BM-5M-^\_M-VM-X%+|^NM-^J^RM-mM-y^R^U^@^@^@\&p^@^@^@^@^@^@ k^UM-+^GrM-ZOM-^\]cM-^AM-T^L5M-\_M-\&M-|-^VM-^G^\[M-^?^Y(M-:^@^@^@^\[p^@^@^@^@^@^@^Xk^UM-+^EM-S'^XM-H@M-^\]M-BgOM-^GM-iM-|B^?rM-^OM-^O^PM-LM-8^@^@^@^\]p^@^@^@^@^@^@^Lk^UM-($M-^LM-aM-%M-^\\M-pM-\`\`M-\*M-\>@M-,M-1^WM-\[M-^VSM-X0'M-\`^@^@^@^Ap^@^@^@^@^@^@lk^UM-+^S\[M-^V.M-YM-1M-V"$W-TM-^EM-^\]B^Xs\`z?M-U^@^@^@5p^@^@^@^@^@^@M-Dk^UM-3M-\[5M-PM-pM-H M-^YM-^YM-^OM-(\\M-^W^MM-^WM-^F^O5^T6jM-.p^@^@^@p^@^@^@^@^@^@^Dk^UM-^\\yM-sM-uM-wM-r^SRM-^XLM-^QM-^^7nM-B^OpM-NFM-^VM-^XR^@^@^@-p^@^@^@^@^@^@\\k^UM-+^PHM-\`M-6^FaZM-^H7M-E^H+M-^\_M-9PM-(M-yM-{o

│ +M-^F^@^@^@4p^@^@^@^@^@^@M-^\\k^UM-3M-Vr^^;.F^RM-3^\]M-0M-:(M-^QM-^\[M-TM-K5'^\[qM-7^@^@^@\#p^@^@^@^@^@^@M-8k^UM-3M-YM-/M-\*M-\&M-HdM-mM-L8^?M-JM-C+M-@M-mM-\#\*M-s^SM-)M-P^@^@^@^Kp^@^@^@^@^@^@M-^Hk^UM-07BhIVRM-m^CKM-dM-ZM-^AM-^EM-^FM-^VM-^T^@^NM-^F-M-q^@^@^@,p^@^@^@^@^@^@Dk^UM-+^LM-oL^SM-^BM-fM-\>"^QYM-xgM-^L;UfM-^@M-R^Ng^Y^@^@^@0p^@^@^@^@^@^@(k^UM-+^HM-/M-5^KM-\]M-^GM-^\]M-^X^XSM-wM-\]M-^\]P^Rc\`M-5M-lM-^E0^@^@^@7p^@^@^@^@^@^@M-^Tk^UM-3M-TM-^NM-7UM-coP^S^PM-^?M-^Z;M-\[M-^VM-y^@^RM-\<M-)M-^IM-^Z^@^@^@2p^@^@^@^@^@^@M-Xk^UM-3M-^M-rM-S+^UM-E\#^DM-QM-^Hf6M-^Z"M-EM-\~M-N\\M-PM-^WZ^@^@^@^^p^@^@^@^@^@^@M-$k^UM-3M-WgM-\\M-PdM-;M-AIM-:dM-EnM-DM-iM-Sa^@G^@M-^@M-^P^@^@^@%p^@^@^@^@^@^@^Tk^UM-+^E^\]" 1M-^Ea/^^Q7M-^MM-^P\!^ZM-7M-^OM-&1M-^KT^@^@^@^@p^@^@^@^@^@^@0k^UM-+ /M-6Y^X)1h^YM-"M-S^NM-^M-DM-OM-^J^YM-\<\&M-GM-Z^@^@^@^Qp^@^@^@^@^@^@^Hk^UM-\!M-'Ynz^TLM-t\#\#M-^\\^SM-^MM-^Z9M-nM-\~M-eXM-^HM-AM-^G^@^@^@^Sp^@^@^@^@^@^@M- k^UM-3M-VM-+\[\!pM-ooiM-@M-^NTM-:wM- M-wq^\]M-8M-F;V^@^@^@$p^@^@^@^@^@^@tk^UM-+^T%-\`M-\&UXM-;M-uM-BM-aM-^\]XM-;M-^H^\\M-:VhM-^\\3^@^@^@\*p^@^@^@^@^@^@|k^UM-.M-1^\\^ZmM--M-0oM-^YM-^JM-\&wM-t M-^FM-^Y ^^hM-^QM-Yh^@^@^@/p^@^@^@^@^@^@M-Lk^UM-3M-\\M-taM-yM- =M-)M-i^NM-us^TP^\\M-C^LM-TlrM-Q^L^@^@^@(p^@^@^@^@^@^@\<k^UM-+^KTM-B+M-TM-^K}M-a^@M-\_M-;M-^CM-\\^^M-uM-\*SM-^VM- M-1F^@^@^@3p^@^@^@^@^@^@M-4k^UM-3M-XM-RM-v7UM-\*%M-lM-DM-HM-mM-VtM-yVx^\\jM-x\`l^@^@^@^Op^@^@^@^@^@^@pk^UM-+^SM-kM-\]M-gM-EM-A)M-(^HM-c\<M-^YM-BM-?M-^\\M-\<M-9^^M-^\_rM-^R^@^@^@^Np^@^@^@^@^@^@^Pk^UM-(M-z^Q/^CM-^OM-5'TM-a^\_@M-FM-HM-\]|zM-I^CM-FmM-^X^@^@^@^Mp^@^@^@^@^@^@^\\k^UM-+^F^K\]^KM-1QM- ^XM-OcG^ZM-9M-a^VG:M-6M-t8^D^@^@^@^Ep^@^@^@^@^@^@Lk^UM-+^Nb%M-nM-\&QM-uOFVWM-3\~M-\~M-\<M-Ls^\\^NM-^OM^@^@^@^Dp^@^@^@^@^@^@8k^UM-+

│ +M-0M-e^RM-^\[M-\!M-^LNM-LM-^TM-^\]M-\#M-|0^F?M-2M-^^M-UM-:M-)p^@^@^@p^@^@^@^@^@^@^Dk^UM-3MM-^EM-\#^\]gM-P0"M-^GyM-(M-(M-nM-.M-2M-^O"^\[D$M-T^@^@^@^\_p^@^@^@^@^@^@xk^UM-.M-0M-^E\!M-QM-^J^W

│ +^WM-\*uu.M-|M-r^KM-?M-3M-(M-hM-c4^@^@^@ p^@^@^@^@^@^@M-^@k^UM-.M-1M-DM-\>M-^KFM-^D^AM-^\\^Y4M-^JM-^T^\]fM-8M-^IM-8M-1^XM-^G4^@^@^@"p^@^@^@^@^@^@@k^UM-+^L^EM-BuM-6M-G cM-BM-JM-^WM-^CM-(M-}M-8^\_M-rM-5M-\[M-^NM-^\[^@^@^@6p^@^@^@^@^@^@Xk^UM-+^PM-vM-eM-\&M-m\_M-C5M-KM-MM-6^^M-\*eM-EM-:M-h^\\M-\]Y^A^@^@^@\!p^@^@^@^@^@^@M-Pk^UM-3M-\]M-%M-hM-tM-ZM-oM-\#bJ1fzgM-CM-FpM-F^YUM-^^G^@^@^@^Pp^@^@^@^@^@^@M-Hk^UM-3M-\\M-jiM-^YM-YM-9,bM-^YM- ^X8L M-^ZM-^HIM-^TM-^\[M-\[M-\`^@^@^@^Lp^@^@^@^@^@^@$k^UM-+^G\[ZM-KM-qM-^NM-^KM-\`q^PM-}Zs4M-YM-^K+$M-pM-^ZM-(p^@^@^@p^@^@^@^@^@^@^Dk^UM--)M-2eM-^KM-^S^RL{M-\#M-)M-v\\M-+^DRrG\>^EYM-7^@^@^@.p^@^@^@^@^@^@M-Tk^UM-3M-^M-\!\>\_^PM-\\M-^@M-BM-\&M-^\[M-k M-+M-L=M-OM-'xM-^OM-{u^@^@^@^Fp^@^@^@^@^@^@M-0k^UM-3M-XM-E%M-Q?&,;M-cM-\!rM-zM-RM-^B^M^WM-^\\^C{8^\[^@^@^@^Xp^@^@^@^@^@^@M-^Xk^UM-3M-UM-kM-mM-^B=M-SR{3M-2XM-hM-}^^M-^LM-in M-yM-/0^@^@^@^Cp^@^@^@^@^@^@M-@k^UM-3M-ZM-^TM-EM-wO^NM-k\<o^HZM-BV^\]YM-^ZM-&\*\]tM-^\_^@^@^@^Gp^@^@^@^@^@^@Tk^UM-+^OM-fM-AM-^AM-^Yd^CM- ^TM-^S@^B(vM-^T,M-OM-^GM-=M-A^Q^@^@^@^Hp^@^@^@^@^@^@M-^Pk^UM-3M-T^@^@^@^C^@^@^@^H^@^@^@^C^@^@^@^E^@^@^@^C^@^@^@^E^@^@^@^D^@^@^@^F^@^@^@^@^@^@^@^H^@^@^@^G^@^@^@^@^@^@^@^A^@^@^@^A^@^@^@^@^@^@^@^H^@^@^@^F^@^@^@^@^@^@^@^G^@^@^@^A^@^@^@^E^@^@^@^@^@^@^@^E^@^@^@^B^@^@^@^A^@^@^@^H^@^@^@^B^@^@^@^@^@^@^@^C^@^@^@^@^@^@^@^B^@^@^@ ^@^@^@^@^@^@^@^G^@^@^@^D^@^@^@^E^@^@^@ ^@^@^@^@^@^@^@^A^@^@^@^E^@^@^@^D^@^@^@^@^@^@^@^@^@^@^@^A^@^@^@^D^@^@^@^F^@^@^@^G^@^@^@^F^@^@^@^B^@^@^@^@^@^@^@^G^@^@^@^D^@^@^@^A^@^@^@^F^@^@^@^F^@^@^@^@zM--M-^WM-^S^CM-^\[M-ZZzM-^\[M-?M-:M-gM-O?^YM-^HsM-Nx

│ -P pack-b6c95ba1f7af8614dc20435455518e095c908a4a.pack

│ -P pack-c703eeb1731905b8af63479dee9d430309ff9acc.pack

│ +P pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.pack

│ +P pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.pack

│ -=== FILE: .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.idx (3704 bytes) ===

│ +=== FILE: .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.idx (1128 bytes) ===

│ -=== FILE: .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.pack (10029 bytes) ===

│ +=== FILE: .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.mtimes (60 bytes) ===

│ -=== FILE: .git/objects/pack/pack-b6c95ba1f7af8614dc20435455518e095c908a4a.rev (428 bytes) ===

│ +=== FILE: .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.pack (197 bytes) ===

│ -=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.idx (1100 bytes) ===

│ +=== FILE: .git/objects/pack/pack-4444d54877ae5c9b97a7672ed42ed728c0fb4902.rev (60 bytes) ===

│ -=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.mtimes (56 bytes) ===

│ +=== FILE: .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.idx (6056 bytes) ===

│ -=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.pack (54 bytes) ===

│ +=== FILE: .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.pack (13873 bytes) ===

│ -=== FILE: .git/objects/pack/pack-c703eeb1731905b8af63479dee9d430309ff9acc.rev (56 bytes) ===

│ +=== FILE: .git/objects/pack/pack-6cbb96b1c5171d99b24a93b426b79838fdab094d.rev (764 bytes) ===

│ -81d25485bc9aa7e46932b3821658495a10b4badc refs/heads/main

│ +cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc refs/heads/adopt

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc refs/heads/main

│ +a448caa799795b0749a98e0ddf00aede8bd8096d refs/heads/manual

│ +714e5b90402aeee2e721c60dab96845bb3d85580 refs/heads/recovered

│ -=== FILE: .git/refs/heads/adopt ===

│ -cf5efe3e3f2ff92cb901e9bfaaefaeb8095b0dfc

│ -=== FILE: .git/refs/heads/main ===

│ -8556b0fb978d4a186075062da7ef84cdfc0a9ddc

│ -=== FILE: .git/refs/heads/manual ===

│ -a448caa799795b0749a98e0ddf00aede8bd8096d

│ -=== FILE: .git/refs/heads/recovered ===

│ -66523f6049660c6e6bbb05f788527f7090847d06

└─────────────────────────────────────────────────────────

Observe smaller sizes and possible deltas for similar blobs.

## Step 18: Sample Object Outputs

Commit sample:

tree \<treehash\>

author Jane Doe \<jane@example.com\> 1732200000 +0000

committer Jane Doe \<jane@example.com\> 1732200000 10000

First commit

Tree sample:

100644 blob \<blobHelloHash\> hello.txt

848888 tree \<notesTreeHash\> notes

Blob sample:

Hello World

## Step 19: Dedup Identical Files

Goal: Show one blob stored for identical content.

**ACTION: run these commands**

echo DATA \> a.txt

echo DATA \> b.txt

git add a.txt b.txt

git commit -m "Add two identical files"

git ls-tree HEAD | grep a.txt

git ls-tree HEAD | grep b.txt

\+ echo DATA

\+ echo DATA

\+ git add a.txt b.txt

\+ git commit -m 'Add two identical files'

\[recovered 249a690\] Add two identical files

2 files changed, 2 insertions(+)

create mode 100644 a.txt

create mode 100644 b.txt

\+ grep --color=auto a.txt

\+ git ls-tree HEAD

100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

\+ git ls-tree HEAD

\+ grep --color=auto b.txt

100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 b.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/24/9a690c1d19aa2a235f5a735f6f79e50e7dc8c7

│ .git/objects/35/7954ef73d41aa274c71061516aeb8c6e648b2c

│ .git/objects/76/848c82c784d11d70bd1c0a9d117da3990ffa09

│ .git/refs/heads/recovered

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -seq 20

│ +Add two identical files

│ @@ -915,7 +915,9 @@

│ +100644 76848c82c784d11d70bd1c0a9d117da3990ffa09 0 a.txt

│ +100644 76848c82c784d11d70bd1c0a9d117da3990ffa09 0 b.txt

│ @@ -1008,6 +1010,7 @@

│ +714e5b90402aeee2e721c60dab96845bb3d85580 249a690c1d19aa2a235f5a735f6f79e50e7dc8c7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584521 +0100 commit: Add two identical files

│ @@ -1074,6 +1077,32 @@

│ +714e5b90402aeee2e721c60dab96845bb3d85580 249a690c1d19aa2a235f5a735f6f79e50e7dc8c7 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584521 +0100 commit: Add two identical files

│ +=== FILE: .git/objects/24/9a690c1d19aa2a235f5a735f6f79e50e7dc8c7 \[type: commit | size: 280\] ===

│ +tree 357954ef73d41aa274c71061516aeb8c6e648b2c

│ +parent 714e5b90402aeee2e721c60dab96845bb3d85580

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584521 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584521 +0100

│ +Add two identical files

│ +=== FILE: .git/objects/35/7954ef73d41aa274c71061516aeb8c6e648b2c \[type: tree | size: 424\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ +=== FILE: .git/objects/76/848c82c784d11d70bd1c0a9d117da3990ffa09 \[type: blob | size: 5\] ===

│ +DATA

│ @@ -1121,3 +1150,6 @@

│ +=== FILE: .git/refs/heads/recovered ===

│ +249a690c1d19aa2a235f5a735f6f79e50e7dc8c7

└─────────────────────────────────────────────────────────

Compare blob hashes: they should be identical. Change one file:

**ACTION: run these commands**

echo CHANGED \> b.txt

git add b.txt

git commit -m "Change b.txt"

git ls-tree HEAD | grep b.txt

\+ echo CHANGED

\+ git add b.txt

\+ git commit -m 'Change b.txt'

\[recovered 379a206\] Change b.txt

1 file changed, 1 insertion(+), 1 deletion(-)

\+ git ls-tree HEAD

\+ grep --color=auto b.txt

100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/12/2a193dea5248662cd62b1b7fd4834389a54d89

│ .git/objects/37/9a20639c14335f43117e3ea2eb287918c2aa65

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Add two identical files

│ +Change b.txt

│ @@ -917,7 +917,7 @@

│ -100644 76848c82c784d11d70bd1c0a9d117da3990ffa09 0 b.txt

│ +100644 e9d25acc78c93ae353d489e51a83a5aa4dbd802e 0 b.txt

│ @@ -1011,6 +1011,7 @@

│ +249a690c1d19aa2a235f5a735f6f79e50e7dc8c7 379a20639c14335f43117e3ea2eb287918c2aa65 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584563 +0100 commit: Change b.txt

│ @@ -1078,6 +1079,21 @@

│ +249a690c1d19aa2a235f5a735f6f79e50e7dc8c7 379a20639c14335f43117e3ea2eb287918c2aa65 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584563 +0100 commit: Change b.txt

│ +=== FILE: .git/objects/12/2a193dea5248662cd62b1b7fd4834389a54d89 \[type: tree | size: 424\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ @@ -1101,6 +1117,14 @@

│ +=== FILE: .git/objects/37/9a20639c14335f43117e3ea2eb287918c2aa65 \[type: commit | size: 269\] ===

│ +tree 122a193dea5248662cd62b1b7fd4834389a54d89

│ +parent 249a690c1d19aa2a235f5a735f6f79e50e7dc8c7

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584563 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584563 +0100

│ +Change b.txt

│ @@ -1151,5 +1175,5 @@

│ -249a690c1d19aa2a235f5a735f6f79e50e7dc8c7

│ +379a20639c14335f43117e3ea2eb287918c2aa65

└─────────────────────────────────────────────────────────

Now blob hash for 'b.txt' differs (new content). Demonstrates dedup.

## Step 20: Same Name, Same Content

Goal: No New Object - Show that overwriting a file path with identical content produces no new

blob, tree, or commit.

**ACTION: run these commands**

echo SAMPLE \> single.txt

git add single.txt

git commit -m "Add single.txt"

git ls-tree HEAD | grep single.txt \# note blob hash H1

\# Overwrite with SAME content

echo SAMPLE \> single.txt \# same bytes again

git add single.txt \# stage (no change)

git status \# should say: nothing to commit, working tree clean

git ls-tree HEAD | grep single.txt \# still blob hash H1

\+ echo SAMPLE

\+ git add single.txt

\+ git commit -m 'Add single.txt'

\[recovered daa631d\] Add single.txt

1 file changed, 1 insertion(+)

create mode 100644 single.txt

\+ git ls-tree HEAD

\+ grep --color=auto single Cvt

grep: Cvt: No such file or directory

\+ echo SAMPLE

\+ git add single.txt

\+ git status

On branch recovered

nothing to commit, working tree clean

\+ git ls-tree HEAD

\+ grep --color=auto single.txt

100644 blob 97b9e11b3f277dc71e1225bfce4681c530c3be9d single.txt

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/97/b9e11b3f277dc71e1225bfce4681c530c3be9d

│ .git/objects/bf/5482f1cc99e17126b153308e1d9a2cb78b8b61

│ .git/objects/da/a631d4dae93a485df529152669da83f1536a6d

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Change b.txt

│ +Add single.txt

│ @@ -926,6 +926,7 @@

│ +100644 97b9e11b3f277dc71e1225bfce4681c530c3be9d 0 single.txt

│ @@ -1012,6 +1013,7 @@

│ +379a20639c14335f43117e3ea2eb287918c2aa65 daa631d4dae93a485df529152669da83f1536a6d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584656 +0100 commit: Add single.txt

│ @@ -1080,6 +1082,7 @@

│ +379a20639c14335f43117e3ea2eb287918c2aa65 daa631d4dae93a485df529152669da83f1536a6d lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584656 +0100 commit: Add single.txt

│ @@ -1128,6 +1131,32 @@

│ +=== FILE: .git/objects/97/b9e11b3f277dc71e1225bfce4681c530c3be9d \[type: blob | size: 7\] ===

│ +SAMPLE

│ +=== FILE: .git/objects/bf/5482f1cc99e17126b153308e1d9a2cb78b8b61 \[type: tree | size: 462\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob 97b9e11b3f277dc71e1225bfce4681c530c3be9d single.txt

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ +=== FILE: .git/objects/da/a631d4dae93a485df529152669da83f1536a6d \[type: commit | size: 271\] ===

│ +tree bf5482f1cc99e17126b153308e1d9a2cb78b8b61

│ +parent 379a20639c14335f43117e3ea2eb287918c2aa65

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584656 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584656 +0100

│ +Add single.txt

│ @@ -1175,5 +1204,5 @@

│ -379a20639c14335f43117e3ea2eb287918c2aa65

│ +daa631d4dae93a485df529152669da83f1536a6d

└─────────────────────────────────────────────────────────

Explanation:

  - You cannot have two files with the same name in one tree; the path is a unique key.

  - Writing the same bytes yields the same blob hash; Git detects no change, so no new tree or commit is created.

  - Attempting ‘git commit does nothing because the index matches the last commit.

## Step 21: Same Name, Different Content

Goal: New Blob & Tree Entry - Overwriting the same path with different bytes creates a new blob and (if committed) a new tree and commit.

**ACTION: run these commands**

\# Starting from previous state where single.txt exists

git rev-parse HEAD \# record commit C1

git ls-tree HEAD | grep single.txt \# blob hash H1

\# Change content

echo CHANGED \> single.txt

git add single.txt

git commit -m "Modify single.txt" \# creates new commit C2

git ls-tree HEAD | grep single.txt \# blob hash H2 (different)

git diff C1..HEAD -- single.txt \# shows content difference

\+ git rev-parse HEAD

daa631d4dae93a485df529152669da83f1536a6d

\+ grep --color=auto single.txt

\+ git ls-tree HEAD

100644 blob 97b9e11b3f277dc71e1225bfce4681c530c3be9d single.txt

\+ echo CHANGED

\+ git add single.txt

\+ git commit -m 'Modify single.txt'

\[recovered 0409b3c\] Modify single.txt

1 file changed, 1 insertion(+), 1 deletion(-)

\+ grep --color=auto single.txt

\+ git ls-tree HEAD

100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e single.txt

\+ git diff C1..HEAD -- single.txt

fatal: bad revision 'C1..HEAD'

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/04/09b3cc3b6a2841a75e85417f27d76659b5da24

│ .git/objects/e3/caf094dfa8e478c36acf82d2831b6ec5a04b69

│ \~ Contenu / changements lisibles :

│ @@ -1,5 +1,5 @@

│ -Add single.txt

│ +Modify single.txt

│ @@ -926,7 +926,7 @@

│ -100644 97b9e11b3f277dc71e1225bfce4681c530c3be9d 0 single.txt

│ +100644 e9d25acc78c93ae353d489e51a83a5aa4dbd802e 0 single.txt

│ @@ -1014,6 +1014,7 @@

│ +daa631d4dae93a485df529152669da83f1536a6d 0409b3cc3b6a2841a75e85417f27d76659b5da24 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584934 +0100 commit: Modify single.txt

│ @@ -1083,6 +1084,15 @@

│ +daa631d4dae93a485df529152669da83f1536a6d 0409b3cc3b6a2841a75e85417f27d76659b5da24 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584934 +0100 commit: Modify single.txt

│ +=== FILE: .git/objects/04/09b3cc3b6a2841a75e85417f27d76659b5da24 \[type: commit | size: 274\] ===

│ +tree e3caf094dfa8e478c36acf82d2831b6ec5a04b69

│ +parent daa631d4dae93a485df529152669da83f1536a6d

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584934 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796584934 +0100

│ +Modify single.txt

│ @@ -1157,6 +1167,21 @@

│ +=== FILE: .git/objects/e3/caf094dfa8e478c36acf82d2831b6ec5a04b69 \[type: tree | size: 462\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e single.txt

│ +100644 blob 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 travel.txt

│ @@ -1204,5 +1229,5 @@

│ -daa631d4dae93a485df529152669da83f1536a6d

│ +0409b3cc3b6a2841a75e85417f27d76659b5da24

└─────────────────────────────────────────────────────────

Explanation:

  - New file bytes \> new blob object (hash H2) written under ‘.git/objects'.

  - New tree written referencing H2 instead of H1.

  - New commit references the new tree. Old blob H1 still exists and remains reachable via parent commit C1.

Key Point: Path names are unique; changing content under the same name either reuses the existing blob (identical content) or introduces a new blob (different content). There is never "two files with the same name" simultaneously—only successive versions.

## Step 22: Rename vs Edit Comparison

Goal: Show rename keeps blob hash; edit changes it.

**ACTION: run these commands**

echo Hello \> rename.txt

git add rename.txt

git commit -m "Add rename.txt"

git ls-tree HEAD | grep rename.txt

\# Rename only

git mv rename.txt renamed.txt

git commit -m "Rename file"

\--- PAGE 21 ---

git ls-tree HEAD | grep renamed.txt

\# Edit content

echo HelloAgain \> renamed.txt

git add renamed.txt

git commit -m "Edit renamed.txt"

git ls-tree HEAD | grep renamed.txt

\+ echo Hello

\+ git add rename.txt

\+ git commit -m 'Add rename.txt'

\[recovered 629288e\] Add rename.txt

1 file changed, 1 insertion(+)

create mode 100644 rename.txt

\+ git ls-tree HEAD

\+ grep --color=auto rename.txt

100644 blob e965047ad7c57865823c7d992b1d046ea66edf78 rename.txt

\+ git mv rename.txt renamed.txt

\+ git commit -m 'Rename file'

\[recovered 5b3227c\] Rename file

1 file changed, 0 insertions(+), 0 deletions(-)

rename rename.txt =\> renamed.txt (100%)

\+ --- PAGE 21 ---

\+ '\[' -x /usr/lib/command-not-found '\]'

\+ /usr/lib/command-not-found -- ---

\---: command not found

\+ return 127

\+ git ls-tree HEAD

\+ grep --color=auto renamed.txt

100644 blob e965047ad7c57865823c7d992b1d046ea66edf78 renamed.txt

\+ echo HelloAgain

\+ git add renamed.txt

\+ git commit -m 'Edit renamed.txt'

\[recovered 97ba0bd\] Edit renamed.txt

1 file changed, 1 insertion(+), 1 deletion(-)

\+ grep --color=auto renamed.txt

\+ git ls-tree HEAD

100644 blob 866219f1103e37cc77339a3161607b810439284b renamed.txt

Compare blob hashes: first two commits show same hash (rename only), third commit shows new blob hash (content changed). Demonstrates tree vs blob change.

## Step 23: Simple Reflog Time Travel

Goal: Move back to a previous HEAD position.

**ACTION: run these commands**

echo Linel \>\> travel.txt; git add travel.txt; git commit -m "Travel 1"

echo Line2 \>\> travel.txt; git add travel.txt; git commit -m "Travel 2"

echo Line3 \>\> travel.txt; git add travel.txt; git commit -m "Travel 3"

git reflog show

\# Choose an earlier entry, e.g. HEAD@{2}

git checkout HEAD@{2}

cat travel.txt

\# Return to latest branch tip

git switch main

\+ echo Linel

\+ git add travel.txt

\+ git commit -m 'Travel 1'

\[recovered 948f7f3\] Travel 1

1 file changed, 1 insertion(+)

\+ echo Line2

\+ git add travel.txt

\+ git commit -m 'Travel 2'

\[recovered 4805833\] Travel 2

1 file changed, 1 insertion(+)

\+ echo Line3

\+ git add travel.txt

\+ git commit -m 'Travel 3'

\[recovered 0e2b372\] Travel 3

1 file changed, 1 insertion(+)

\+ git reflog show

0e2b372 (HEAD -\> recovered) HEAD@{0}: commit: Travel 3

4805833 HEAD@{1}: commit: Travel 2

948f7f3 HEAD@{2}: commit: Travel 1

97ba0bd HEAD@{3}: commit: Edit renamed.txt

5b3227c HEAD@{4}: commit: Rename file

629288e HEAD@{5}: commit: Add rename.txt

0409b3c HEAD@{6}: commit: Modify single.txt

daa631d HEAD@{7}: commit: Add single.txt

379a206 HEAD@{8}: commit: Change b.txt

249a690 HEAD@{9}: commit: Add two identical files

714e5b9 HEAD@{10}: commit: seq 20

dc83a86 HEAD@{11}: commit: seq 19

bd703ab HEAD@{12}: commit: seq 18

88514da HEAD@{13}: commit: seq 17

c225faa HEAD@{14}: commit: seq 16

52a3edf HEAD@{15}: commit: seq 15

f47a631 HEAD@{16}: commit: seq 14

27615b5 HEAD@{17}: commit: seq 13

5a90736 HEAD@{18}: commit: seq 12

8d5527f HEAD@{19}: commit: seq 11

e73631f HEAD@{20}: commit: seq 10

2e5bb7e HEAD@{21}: commit: seq 9

1e575d1 HEAD@{22}: commit: seq 8

71fe80a HEAD@{23}: commit: seq 7

81a1bb1 HEAD@{24}: commit: seq 6

5a0cefa HEAD@{25}: commit: seq 5

ecbb058 HEAD@{26}: commit: seq 4

6c61a8c HEAD@{27}: commit: seq 3

faea5dd HEAD@{28}: commit: seq 2

3326347 HEAD@{29}: commit: seq 1

66523f6 HEAD@{30}: commit: Update find.txt

3b13313 HEAD@{31}: commit: Add find.txt

acb0ced HEAD@{32}: checkout: moving from acb0cedff08cfb3ffc5eb546280a05d38c616a26 to recovered

acb0ced HEAD@{33}: checkout: moving from main to HEAD@{1}

8556b0f (main) HEAD@{34}: reset: moving to HEAD\~1

acb0ced HEAD@{35}: commit: Travel 3

8556b0f (main) HEAD@{36}: commit: Travel 2

a878d5e HEAD@{37}: commit: Travel 1

81d2548 HEAD@{38}: checkout: moving from temproot to main

086d64c HEAD@{39}: commit: Root commit

81d2548 HEAD@{40}: checkout: moving from main to temproot

81d2548 HEAD@{41}: commit: delta 25

90014f2 HEAD@{42}: commit: delta 24

48272fa HEAD@{43}: commit: delta 23

14af8b4 HEAD@{44}: commit: delta 22

337ef28 HEAD@{45}: commit: delta 21

34e0f0f HEAD@{46}: commit: delta 20

582c20c HEAD@{47}: commit: delta 19

bb9e110 HEAD@{48}: commit: delta 18

f6be284 HEAD@{49}: commit: delta 17

2f1a37d HEAD@{50}: commit: delta 16

9fb0d80 HEAD@{51}: commit: delta 15

29d6e40 HEAD@{52}: commit: delta 14

6ae2e68 HEAD@{53}: commit: delta 13

b2a8f31 HEAD@{54}: commit: delta 12

890d1b8 HEAD@{55}: commit: delta 11

a00426d HEAD@{56}: commit: delta 10

294b60c HEAD@{57}: commit: delta 9

72f86d0 HEAD@{58}: commit: delta 8

105ccc3 HEAD@{59}: commit: delta 7

6ae58a8 HEAD@{60}: commit: delta 6

c6337fa HEAD@{61}: commit: delta 5

3cc897c HEAD@{62}: commit: delta 4

9f14620 HEAD@{63}: commit: delta 3

402486d HEAD@{64}: commit: delta 2

72162f8 HEAD@{65}: commit: delta 1

934527f HEAD@{66}: commit: Change h2.txt

4294c0b HEAD@{67}: commit: Add identical content files

7bf045f (tag: vl, tag: v1) HEAD@{68}: checkout: moving from 15218d6c8f630fb0fc8338cf3d56d0e2359e185a to main

15218d6 HEAD@{69}: commit: Detached commit

5488629 HEAD@{70}: checkout: moving from main to HEAD\~1

7bf045f (tag: vl, tag: v1) HEAD@{71}: commit: Update greeting

5488629 HEAD@{72}: commit (initial): First commit

\+ git checkout '“HEAD@{2}”'

error: pathspec '“HEAD@{2}”' did not match any file(s) known to git

\+ cat travel.txt

THREE

Linel

Line2

Line3

\+ git switch main

Switched to branch 'main'

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/0e/2b3725263fc3caac39f6b88d1c43122992eacd

│ .git/objects/10/df18e03fb18ac7b490026947340dc0ca2033be

│ .git/objects/3b/957998d92dfa59cc1ac5be282584f42eb14764

│ .git/objects/48/058334a744f7f3d45f0a9ee29e23c25a57ee21

│ .git/objects/4a/8a69d25df6b8f6f1cb19ffef84ad43dca38605

│ .git/objects/62/7146b86e80d6c0dcb52bae7143e6e98c9ebcf9

│ .git/objects/94/8f7f3aa3946578a1328bf2c67402b54b952642

│ .git/objects/bc/a308d2ae528734cafa0eb11d7e650db150838e

│ .git/objects/fd/ef4e178bf4c2318d268544b00fba8d6643616a

│ \~ Contenu / changements lisibles :

│ @@ -1,8 +1,8 @@

│ -Edit renamed.txt

│ +Travel 3

│ -ref: refs/heads/recovered

│ +ref: refs/heads/main

│ @@ -915,20 +915,13 @@

│ -100644 76848c82c784d11d70bd1c0a9d117da3990ffa09 0 a.txt

│ -100644 e9d25acc78c93ae353d489e51a83a5aa4dbd802e 0 b.txt

│ -100644 bfa780f1839e77573e7bd6fc65056c5dd150702b 0 find.txt

│ -100644 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee 0 manual.txt

│ -100644 866219f1103e37cc77339a3161607b810439284b 0 renamed.txt

│ -100644 0ff3bbb9c8bba2291654cd64067fa417ff54c508 0 seq.txt

│ -100644 e9d25acc78c93ae353d489e51a83a5aa4dbd802e 0 single.txt

│ -100644 0aa1a36514e4c4e1c60dfa40a5db84ef76773671 0 travel.txt

│ +100644 6333d309717a57d69a89f7952e6acba59bc86de6 0 travel.txt

│ @@ -1019,6 +1012,10 @@

│ +97ba0bdf6444891daa3ebd63a20354436c1fc8f1 948f7f3aa3946578a1328bf2c67402b54b952642 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585191 +0100 commit: Travel 1

│ +948f7f3aa3946578a1328bf2c67402b54b952642 48058334a744f7f3d45f0a9ee29e23c25a57ee21 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585192 +0100 commit: Travel 2

│ +48058334a744f7f3d45f0a9ee29e23c25a57ee21 0e2b3725263fc3caac39f6b88d1c43122992eacd lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585193 +0100 commit: Travel 3

│ +0e2b3725263fc3caac39f6b88d1c43122992eacd 8556b0fb978d4a186075062da7ef84cdfc0a9ddc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585249 +0100 checkout: moving from recovered to main

│ @@ -1092,6 +1089,9 @@

│ +97ba0bdf6444891daa3ebd63a20354436c1fc8f1 948f7f3aa3946578a1328bf2c67402b54b952642 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585191 +0100 commit: Travel 1

│ +948f7f3aa3946578a1328bf2c67402b54b952642 48058334a744f7f3d45f0a9ee29e23c25a57ee21 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585192 +0100 commit: Travel 2

│ +48058334a744f7f3d45f0a9ee29e23c25a57ee21 0e2b3725263fc3caac39f6b88d1c43122992eacd lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585193 +0100 commit: Travel 3

│ @@ -1101,6 +1101,30 @@

│ +=== FILE: .git/objects/0e/2b3725263fc3caac39f6b88d1c43122992eacd \[type: commit | size: 265\] ===

│ +tree 4a8a69d25df6b8f6f1cb19ffef84ad43dca38605

│ +parent 48058334a744f7f3d45f0a9ee29e23c25a57ee21

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585193 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585193 +0100

│ +Travel 3

│ +=== FILE: .git/objects/10/df18e03fb18ac7b490026947340dc0ca2033be \[type: tree | size: 501\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 866219f1103e37cc77339a3161607b810439284b renamed.txt

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e single.txt

│ +100644 blob 627146b86e80d6c0dcb52bae7143e6e98c9ebcf9 travel.txt

│ @@ -1145,6 +1169,11 @@

│ +=== FILE: .git/objects/3b/957998d92dfa59cc1ac5be282584f42eb14764 \[type: blob | size: 18\] ===

│ +THREE

│ +Linel

│ +Line2

│ @@ -1161,6 +1190,30 @@

│ +=== FILE: .git/objects/48/058334a744f7f3d45f0a9ee29e23c25a57ee21 \[type: commit | size: 265\] ===

│ +tree fdef4e178bf4c2318d268544b00fba8d6643616a

│ +parent 948f7f3aa3946578a1328bf2c67402b54b952642

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585192 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585192 +0100

│ +Travel 2

│ +=== FILE: .git/objects/4a/8a69d25df6b8f6f1cb19ffef84ad43dca38605 \[type: tree | size: 501\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 866219f1103e37cc77339a3161607b810439284b renamed.txt

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e single.txt

│ +100644 blob bca308d2ae528734cafa0eb11d7e650db150838e travel.txt

│ @@ -1169,6 +1222,10 @@

│ +=== FILE: .git/objects/62/7146b86e80d6c0dcb52bae7143e6e98c9ebcf9 \[type: blob | size: 12\] ===

│ +THREE

│ +Linel

│ @@ -1199,6 +1256,14 @@

│ +=== FILE: .git/objects/94/8f7f3aa3946578a1328bf2c67402b54b952642 \[type: commit | size: 265\] ===

│ +tree 10df18e03fb18ac7b490026947340dc0ca2033be

│ +parent 97ba0bdf6444891daa3ebd63a20354436c1fc8f1

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585191 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585191 +0100

│ +Travel 1

│ @@ -1210,6 +1275,12 @@

│ +=== FILE: .git/objects/bc/a308d2ae528734cafa0eb11d7e650db150838e \[type: blob | size: 24\] ===

│ +THREE

│ +Linel

│ +Line2

│ +Line3

│ @@ -1264,6 +1335,22 @@

│ +=== FILE: .git/objects/fd/ef4e178bf4c2318d268544b00fba8d6643616a \[type: tree | size: 501\] ===

│ +100644 blob 76848c82c784d11d70bd1c0a9d117da3990ffa09 a.txt

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e b.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob bfa780f1839e77573e7bd6fc65056c5dd150702b find.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +100644 blob 959dc3b40ced75dbc1c9b12026e0f9ec35eb59ee manual.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 866219f1103e37cc77339a3161607b810439284b renamed.txt

│ +100644 blob 0ff3bbb9c8bba2291654cd64067fa417ff54c508 seq.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e single.txt

│ +100644 blob 3b957998d92dfa59cc1ac5be282584f42eb14764 travel.txt

│ @@ -1311,5 +1398,5 @@

│ -97ba0bdf6444891daa3ebd63a20354436c1fc8f1

│ +0e2b3725263fc3caac39f6b88d1c43122992eacd

└─────────────────────────────────────────────────────────

\+ git checkout 'HEAD@{2}'

Note: switching to 'HEAD@{2}'.

You are in 'detached HEAD' state. You can look around, make experimental

changes and commit them, and you can discard any commits you make in this

state without impacting any branches by switching back to a branch.

If you want to create a new branch to retain commits you create, you may

do so (now or later) by using -c with the switch command. Example:

git switch -c \<new-branch-name\>

Or undo this operation with:

git switch -

Turn off this advice by setting config variable advice.detachedHead to false

HEAD is now at 4805833 Travel 2

\+ cat travel.txt

THREE

Linel

Line2

\+ git switch main

Previous HEAD position was 4805833 Travel 2

Switched to branch 'main'

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ \~ Contenu / changements lisibles :

│ @@ -1016,6 +1016,8 @@

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc 48058334a744f7f3d45f0a9ee29e23c25a57ee21 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585312 +0100 checkout: moving from main to HEAD@{2}

│ +48058334a744f7f3d45f0a9ee29e23c25a57ee21 8556b0fb978d4a186075062da7ef84cdfc0a9ddc lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585312 +0100 checkout: moving from 48058334a744f7f3d45f0a9ee29e23c25a57ee21 to main

└─────────────────────────────────────────────────────────

Shows temporal pointer history and restoration.

## Step 24: Merge Conflict Demo (Optimistic Concurrency)

Goal: Two branches edit same line; resolve conflict.

**ACTION: run these commands**

echo Start \> conflict.txt

git add conflict.txt

git commit -m "Base"

git branch featureA

git branch featureB

git switch featureA

echo A \> conflict.txt

git add conflict.txt

git commit -m "Feature A change"

git switch featureB

echo B \> conflict.txt

git add conflict.txt

git commit -m "Feature B change"

git switch main

git merge featureA

git merge featureB \# Expect conflict

\+ echo Start

\+ git add conflict.txt

\+ git commit -m Base

\[main 390152e\] Base

1 file changed, 1 insertion(+)

create mode 100644 conflict.txt

\+ git branch featureA

\+ git branch featureB

\+ git switch featureA

Switched to branch 'featureA'

\+ echo A

\+ git add conflict.txt

\+ git commit -m 'Feature A change'

\[featureA 1c04ae7\] Feature A change

1 file changed, 1 insertion(+), 1 deletion(-)

\+ git switch featureB

Switched to branch 'featureB'

\+ echo B

\+ git add conflict.txt

\+ git commit -m 'Feature B change'

\[featureB f3d245a\] Feature B change

1 file changed, 1 insertion(+), 1 deletion(-)

\+ git switch main

Switched to branch 'main'

\+ git merge featureA

Updating 390152e..1c04ae7

Fast-forward

conflict.txt | 2 +-

1 file changed, 1 insertion(+), 1 deletion(-)

\+ git merge featureB

Auto-merging conflict.txt

CONFLICT (content): Merge conflict in conflict.txt

Automatic merge failed; fix conflicts and then commit the result.

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/AUTO\_MERGE

│ .git/MERGE\_HEAD

│ .git/MERGE\_MODE

│ .git/MERGE\_MSG

│ .git/logs/refs/heads/featureA

│ .git/logs/refs/heads/featureB

│ .git/objects/1c/04ae718cbd671714694678fb2752898030608c

│ .git/objects/21/cf8fc6560397a60fe08f616e65156891a8478f

│ .git/objects/22/3b7836fb19fdf64ba2d3cd6173c6a283141f78

│ .git/objects/2d/b73525489cab2b8781e5f402a84461fad74c35

│ .git/objects/39/0152e497177cabf7a510c1e6101e9caf5f7798

│ .git/objects/3b/62dc189c203601f9538b4ff33d75f08a02a9e5

│ .git/objects/ab/46039793b5b731c5c8dbba9426d1cea3c060d8

│ .git/objects/d4/0f47b9a2a42f8dee1debc09ece9f46015ae1b1

│ .git/objects/f3/9bb6e25e16c76324e8a4472231e65c6e0fb363

│ .git/objects/f3/d245ac5d9b086d6691c36f5dc0f7ae62b6d761

│ .git/objects/f7/0f10e4db19068f79bc43844b49f3eece45c4e8

│ .git/refs/heads/featureA

│ .git/refs/heads/featureB

│ .git/refs/heads/main

│ \~ Contenu / changements lisibles :

│ @@ -1,11 +1,25 @@

│ +=== FILE: .git/AUTO\_MERGE ===

│ +2db73525489cab2b8781e5f402a84461fad74c35

│ -Travel 3

│ +Feature B change

│ +=== FILE: .git/MERGE\_HEAD ===

│ +f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761

│ +=== FILE: .git/MERGE\_MODE ===

│ +=== FILE: .git/MERGE\_MSG ===

│ +Merge branch 'featureB'

│ +\# Conflicts:

│ +\# conflict.txt

│ -acb0cedff08cfb3ffc5eb546280a05d38c616a26

│ +1c04ae718cbd671714694678fb2752898030608c

│ @@ -916,6 +930,9 @@

│ +100644 3b62dc189c203601f9538b4ff33d75f08a02a9e5 1 conflict.txt

│ +100644 f70f10e4db19068f79bc43844b49f3eece45c4e8 2 conflict.txt

│ +100644 223b7836fb19fdf64ba2d3cd6173c6a283141f78 3 conflict.txt

│ @@ -1018,10 +1035,25 @@

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585452 +0100 commit: Base

│ +390152e497177cabf7a510c1e6101e9caf5f7798 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585453 +0100 checkout: moving from main to featureA

│ +390152e497177cabf7a510c1e6101e9caf5f7798 1c04ae718cbd671714694678fb2752898030608c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585453 +0100 commit: Feature A change

│ +1c04ae718cbd671714694678fb2752898030608c 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585454 +0100 checkout: moving from featureA to featureB

│ +390152e497177cabf7a510c1e6101e9caf5f7798 f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585454 +0100 commit: Feature B change

│ +f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585454 +0100 checkout: moving from featureB to main

│ +390152e497177cabf7a510c1e6101e9caf5f7798 1c04ae718cbd671714694678fb2752898030608c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585455 +0100 merge featureA: Fast-forward

│ +=== FILE: .git/logs/refs/heads/featureA ===

│ +0000000000000000000000000000000000000000 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585452 +0100 branch: Created from main

│ +390152e497177cabf7a510c1e6101e9caf5f7798 1c04ae718cbd671714694678fb2752898030608c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585453 +0100 commit: Feature A change

│ +=== FILE: .git/logs/refs/heads/featureB ===

│ +0000000000000000000000000000000000000000 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585452 +0100 branch: Created from main

│ +390152e497177cabf7a510c1e6101e9caf5f7798 f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585454 +0100 commit: Feature B change

│ @@ -1056,6 +1088,8 @@

│ +8556b0fb978d4a186075062da7ef84cdfc0a9ddc 390152e497177cabf7a510c1e6101e9caf5f7798 lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585452 +0100 commit: Base

│ +390152e497177cabf7a510c1e6101e9caf5f7798 1c04ae718cbd671714694678fb2752898030608c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585455 +0100 merge featureA: Fast-forward

│ @@ -1141,6 +1175,27 @@

│ +=== FILE: .git/objects/1c/04ae718cbd671714694678fb2752898030608c \[type: commit | size: 273\] ===

│ +tree d40f47b9a2a42f8dee1debc09ece9f46015ae1b1

│ +parent 390152e497177cabf7a510c1e6101e9caf5f7798

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585453 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585453 +0100

│ +Feature A change

│ +=== FILE: .git/objects/21/cf8fc6560397a60fe08f616e65156891a8478f \[type: tree | size: 289\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob 223b7836fb19fdf64ba2d3cd6173c6a283141f78 conflict.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ +=== FILE: .git/objects/22/3b7836fb19fdf64ba2d3cd6173c6a283141f78 \[type: blob | size: 2\] ===

│ +B

│ @@ -1149,6 +1204,16 @@

│ +=== FILE: .git/objects/2d/b73525489cab2b8781e5f402a84461fad74c35 \[type: tree | size: 289\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob ab46039793b5b731c5c8dbba9426d1cea3c060d8 conflict.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ @@ -1171,6 +1236,17 @@

│ +=== FILE: .git/objects/39/0152e497177cabf7a510c1e6101e9caf5f7798 \[type: commit | size: 261\] ===

│ +tree f39bb6e25e16c76324e8a4472231e65c6e0fb363

│ +parent 8556b0fb978d4a186075062da7ef84cdfc0a9ddc

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585452 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585452 +0100

│ +Base

│ +=== FILE: .git/objects/3b/62dc189c203601f9538b4ff33d75f08a02a9e5 \[type: blob | size: 6\] ===

│ +Start

│ @@ -1277,6 +1353,13 @@

│ +=== FILE: .git/objects/ab/46039793b5b731c5c8dbba9426d1cea3c060d8 \[type: blob | size: 42\] ===

│ +\<\<\<\<\<\<\< HEAD

│ +A

│ +=======

│ +B

│ +\>\>\>\>\>\>\> featureB

│ @@ -1298,6 +1381,16 @@

│ +=== FILE: .git/objects/d4/0f47b9a2a42f8dee1debc09ece9f46015ae1b1 \[type: tree | size: 289\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob f70f10e4db19068f79bc43844b49f3eece45c4e8 conflict.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ @@ -1337,6 +1430,27 @@

│ +=== FILE: .git/objects/f3/9bb6e25e16c76324e8a4472231e65c6e0fb363 \[type: tree | size: 289\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob 3b62dc189c203601f9538b4ff33d75f08a02a9e5 conflict.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ +=== FILE: .git/objects/f3/d245ac5d9b086d6691c36f5dc0f7ae62b6d761 \[type: commit | size: 273\] ===

│ +tree 21cf8fc6560397a60fe08f616e65156891a8478f

│ +parent 390152e497177cabf7a510c1e6101e9caf5f7798

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585454 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585454 +0100

│ +Feature B change

│ +=== FILE: .git/objects/f7/0f10e4db19068f79bc43844b49f3eece45c4e8 \[type: blob | size: 2\] ===

│ +A

│ @@ -1399,6 +1513,15 @@

│ +=== FILE: .git/refs/heads/featureA ===

│ +1c04ae718cbd671714694678fb2752898030608c

│ +=== FILE: .git/refs/heads/featureB ===

│ +f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761

│ +=== FILE: .git/refs/heads/main ===

│ +1c04ae718cbd671714694678fb2752898030608c

└─────────────────────────────────────────────────────────

Open 'conflict.txt‘, resolve manually (choose A, B, or combine), then:

**ACTION: run these commands**

\+vi conflict.txt

\<\<\<\<\<\<\< HEAD

A

\=======

B

\>\>\>\>\>\>\> featureB

\+cat conflict.txt

A

B

git add conflict.txt

git commit -m "Resolve conflict"

\+git add conflict.txt

\+git commit -m "Resolve conflict"

\[main e6d4788\] Resolve conflict

┌─────────────────────────────────────────────────────────

│ \[GIT WATCH\] Changements dans /mnt/c/Users/lanfr144/OneDrive - 365education/Documents/semestre\_3/DAMAS3/EXERCISES/git2/demo-odb/.git

├─────────────────────────────────────────────────────────

│ + Nouveaux fichiers :

│ .git/objects/35/d242ba79ae89ac695e26b3d4c27a8e6f028f9e

│ .git/objects/a3/81466e2eb6b72b74b80c5427ed6a160a6d6082

│ .git/objects/e6/d47883209ac0584c5d9cbd22909131d5c2d79c

│ - Fichiers supprimés :

│ .git/AUTO\_MERGE

│ .git/MERGE\_HEAD

│ .git/MERGE\_MODE

│ .git/MERGE\_MSG

│ \~ Contenu / changements lisibles :

│ @@ -1,23 +1,9 @@

│ -=== FILE: .git/AUTO\_MERGE ===

│ -2db73525489cab2b8781e5f402a84461fad74c35

│ -Feature B change

│ +Resolve conflict

│ -=== FILE: .git/MERGE\_HEAD ===

│ -f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761

│ -=== FILE: .git/MERGE\_MODE ===

│ -=== FILE: .git/MERGE\_MSG ===

│ -Merge branch 'featureB'

│ -\# Conflicts:

│ -\# conflict.txt

│ @@ -930,9 +916,7 @@

│ -100644 3b62dc189c203601f9538b4ff33d75f08a02a9e5 1 conflict.txt

│ -100644 f70f10e4db19068f79bc43844b49f3eece45c4e8 2 conflict.txt

│ -100644 223b7836fb19fdf64ba2d3cd6173c6a283141f78 3 conflict.txt

│ +100644 35d242ba79ae89ac695e26b3d4c27a8e6f028f9e 0 conflict.txt

│ @@ -1042,6 +1026,7 @@

│ +1c04ae718cbd671714694678fb2752898030608c e6d47883209ac0584c5d9cbd22909131d5c2d79c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585631 +0100 commit (merge): Resolve conflict

│ @@ -1090,6 +1075,7 @@

│ +1c04ae718cbd671714694678fb2752898030608c e6d47883209ac0584c5d9cbd22909131d5c2d79c lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585631 +0100 commit (merge): Resolve conflict

│ @@ -1228,6 +1214,10 @@

│ +=== FILE: .git/objects/35/d242ba79ae89ac695e26b3d4c27a8e6f028f9e \[type: blob | size: 4\] ===

│ +A

│ +B

│ @@ -1353,6 +1343,16 @@

│ +=== FILE: .git/objects/a3/81466e2eb6b72b74b80c5427ed6a160a6d6082 \[type: tree | size: 289\] ===

│ +100644 blob ef71e06a6d2cbd2975cdb942d6ddb89238e6f938 adopt.txt

│ +100644 blob 35d242ba79ae89ac695e26b3d4c27a8e6f028f9e conflict.txt

│ +100644 blob b0a2ed7e189cd4be7129878768b552959d9bbe9f delta.txt

│ +100644 blob 04db1f4c9a00f9a070ec4d9c796d521ae37dd3eb h1.txt

│ +100644 blob e9d25acc78c93ae353d489e51a83a5aa4dbd802e h2.txt

│ +100644 blob 557db03de997c86a4a028e1ebd3a1ceb225be238 hello.txt

│ +040000 tree 0f374b7bd1335ab6fada0e33fb64eedc10327717 notes

│ +100644 blob 6333d309717a57d69a89f7952e6acba59bc86de6 travel.txt

│ @@ -1430,6 +1430,15 @@

│ +=== FILE: .git/objects/e6/d47883209ac0584c5d9cbd22909131d5c2d79c \[type: commit | size: 321\] ===

│ +tree a381466e2eb6b72b74b80c5427ed6a160a6d6082

│ +parent 1c04ae718cbd671714694678fb2752898030608c

│ +parent f3d245ac5d9b086d6691c36f5dc0f7ae62b6d761

│ +author lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585631 +0100

│ +committer lanfr144 \<233028507+lanfr144@users.noreply.github.com\> 1796585631 +0100

│ +Resolve conflict

│ @@ -1520,7 +1529,7 @@

│ -1c04ae718cbd671714694678fb2752898030608c

│ +e6d47883209ac0584c5d9cbd22909131d5c2d79c

└─────────────────────────────────────────────────────────

Demonstrates optimistic concurrency via merge, not locking.

# Core Plumbing Commands (Reference)

<table>
<thead>
<tr class="header">
<th>Command</th>
<th>Category</th>
<th>Purpose</th>
</tr>
</thead>
<tbody>
<tr class="odd">
<td>git rev-parse HEAD</td>
<td>Identity</td>
<td>Resolve branch name to commit hash</td>
</tr>
<tr class="even">
<td>git cat-file -t «hash»</td>
<td>Inspection</td>
<td>Show object type</td>
</tr>
<tr class="odd">
<td>git cat-file -s «hash»</td>
<td>Inspection</td>
<td>Show decompressed size</td>
</tr>
<tr class="even">
<td>git cat-file -p «hash»</td>
<td>Inspection</td>
<td>Pretty print / decompress</td>
</tr>
<tr class="odd">
<td>git Is-tree &lt;commit&gt;</td>
<td>Structure</td>
<td>List tree entries</td>
</tr>
<tr class="even">
<td>git rev-list --objects &lt;commit&gt;</td>
<td>Reachability</td>
<td>All reachable objects</td>
</tr>
<tr class="odd">
<td>git hash-object -w &lt;file&gt;</td>
<td>Creation</td>
<td>Store file as blob directly</td>
</tr>
<tr class="even">
<td><p>echo data |</p>
<p>git hash-object -w --stdin</p></td>
<td>Creation</td>
<td></td>
</tr>
<tr class="odd">
<td>git write-tree</td>
<td>Creation</td>
<td>Make tree from index</td>
</tr>
<tr class="even">
<td><p>echo "msg" |</p>
<p>git commit-tree &lt;treehash&gt;</p></td>
<td>Creation</td>
<td></td>
</tr>
<tr class="odd">
<td>git update-ref refs/heads/manual &lt;commithash&gt;</td>
<td>Roots</td>
<td>Attach commit to branch</td>
</tr>
<tr class="even">
<td>git tag -a vX &lt;commithash&gt; -m "Release"</td>
<td>Roots</td>
<td>Create annotated tag</td>
</tr>
<tr class="odd">
<td>git fsck --dangling</td>
<td>Integrity</td>
<td>List unreachable objects</td>
</tr>
<tr class="even">
<td>git count-objects -v</td>
<td>Storage</td>
<td>Loose vs packed stats</td>
</tr>
<tr class="odd">
<td>git gc --aggressive</td>
<td>Storage</td>
<td>Pack &amp; compress objects</td>
</tr>
<tr class="even">
<td>git verify-pack -v .git/objects/pack/*.idx</td>
<td>Storage</td>
<td>Inspect pack entries</td>
</tr>
<tr class="odd">
<td>git reflog show</td>
<td>Temporal</td>
<td>HEAD move history</td>
</tr>
</tbody>
</table>

REMEMBER

  - Start from a root (branch/tag) and walk commits \> tree(s) \> blobs.

  - HEAD moves do not delete objects; removing roots makes objects collectible.

  - Save interesting detached commits by creating a branch before they expire.

# ANEXE

Program to check change in “.git” directory.

\# \~/.git\_watch.sh

\_GIT\_WATCH\_ENABLED=1

\_GIT\_WATCH\_STATE\_DIR="${TMPDIR:-/tmp}/git\_watch\_$$"

mkdir -p "$\_GIT\_WATCH\_STATE\_DIR"

\_git\_watch\_dump\_readable() {

local git\_dir="$1"

local out\_file="$2"

: \> "$out\_file"

while IFS= read -r -d '' file; do

local rel="${file\#"$git\_dir"/}"

case "$rel" in

\# Objets loose (.git/objects/xx/yyyy...) -\> inspection via git cat-file

objects/\[0-9a-f\]\[0-9a-f\]/\[0-9a-f\]\*)

local oid="${rel\#objects/}"

oid="${oid/\\//}"

local obj\_type obj\_size obj\_content

obj\_type=$(git --git-dir="$git\_dir" cat-file -t "$oid" 2\>/dev/null) || obj\_type="unknown"

obj\_size=$(git --git-dir="$git\_dir" cat-file -s "$oid" 2\>/dev/null) || obj\_size="?"

obj\_content=$(git --git-dir="$git\_dir" cat-file -p "$oid" 2\>/dev/null) || obj\_content="(illisible ou binaire)"

{

echo "=== FILE: .git/$rel \[type: $obj\_type | size: $obj\_size\] ==="

printf '%s\\n' "$obj\_content"

echo ""

} \>\> "$out\_file"

;;

\# Index -\> aperçu lisible via git ls-files --stage

index)

{

echo "=== FILE: .git/index ==="

git --git-dir="$git\_dir" ls-files --stage 2\>/dev/null || echo "(index vide ou illisible)"

echo ""

} \>\> "$out\_file"

;;

\# Fichiers pack -\> taille brute

objects/pack/\*.pack|objects/pack/\*.idx|objects/pack/\*.rev|objects/pack/\*.mtimes)

{

echo "=== FILE: .git/$rel ($(wc -c \< "$file" 2\>/dev/null) bytes) ==="

echo ""

} \>\> "$out\_file"

;;

\# Fichiers texte (.git/HEAD, config, refs/\*, logs/\*, packed-refs, etc.)

\*)

if \[ -f "$file" \]; then

{

echo "=== FILE: .git/$rel ==="

cat -v "$file" 2\>/dev/null

echo ""

} \>\> "$out\_file"

fi

;;

esac

done \< \<(find "$git\_dir" -type f -print0 2\>/dev/null | LC\_ALL=C sort -z)

}

\_git\_watch\_step() {

local was\_xtrace=0

case "$-" in

\*x\*) was\_xtrace=1; set +x ;;

esac

if \[ "$\_GIT\_WATCH\_ENABLED" = "1" \]; then

local git\_dir

git\_dir=$(git rev-parse --git-dir 2\>/dev/null)

if \[ -n "$git\_dir" \] && git\_dir=$(cd "$git\_dir" 2\>/dev/null && pwd); then

local repo\_key

repo\_key=$(printf '%s' "$git\_dir" | cksum | awk '{print $1}')

local cur\_files="$\_GIT\_WATCH\_STATE\_DIR/${repo\_key}.files"

local cur\_dump="$\_GIT\_WATCH\_STATE\_DIR/${repo\_key}.dump"

local prev\_files="$\_GIT\_WATCH\_STATE\_DIR/${repo\_key}.files.prev"

local prev\_dump="$\_GIT\_WATCH\_STATE\_DIR/${repo\_key}.dump.prev"

LC\_ALL=C find "$git\_dir" -type f 2\>/dev/null | sed "s|^$git\_dir|.git|" | sort \> "$cur\_files"

\_git\_watch\_dump\_readable "$git\_dir" "$cur\_dump"

if \[ -f "$prev\_files" \]; then

local added removed

added=$(comm -13 "$prev\_files" "$cur\_files")

removed=$(comm -23 "$prev\_files" "$cur\_files")

if \[ -n "$added" \] || \[ -n "$removed" \] || \! cmp -s "$prev\_dump" "$cur\_dump"; then

echo ""

echo "┌──────────────────────────────────────────────────────────"

echo "│ \[GIT WATCH\] Changements dans $git\_dir"

echo "├──────────────────────────────────────────────────────────"

if \[ -n "$added" \]; then

echo "│ + Nouveaux fichiers :"

printf '│ %s\\n' $added

fi

if \[ -n "$removed" \]; then

echo "│ - Fichiers supprimés :"

printf '│ %s\\n' $removed

fi

echo "│ \~ Contenu / changements lisibles :"

diff -u "$prev\_dump" "$cur\_dump" 2\>/dev/null \\

| grep -E '^(@@|\\+\[^+\]|-\[^-\]|=== FILE:)' \\

| sed 's/^/│ /'

echo "└──────────────────────────────────────────────────────────"

fi

fi

cp "$cur\_files" "$prev\_files"

cp "$cur\_dump" "$prev\_dump"

fi

fi

if \[ "$was\_xtrace" -eq 1 \]; then

set -x

fi

}

if \[\[ "$PROMPT\_COMMAND" \!= \*"\_git\_watch\_step"\* \]\]; then

PROMPT\_COMMAND="\_git\_watch\_step${PROMPT\_COMMAND:+;$PROMPT\_COMMAND}"

fi
