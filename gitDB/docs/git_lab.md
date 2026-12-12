                     Git Object Store Lab
                   Git as a Simple Database
We want to look on Git as a very small database of objects. We focus on: unique identity, how
objects link, how they never change, where they live on disk, and how old objects are cleaned.

The goal is to see core ideas of an object database using plain Git commands and by opening
files under `.git`.


Learning Objectives
•   See how Git stores objects in folders.
•   Understand object identity: name comes from the content (hash).
•   Learn object kinds: blob (file data), tree (folder list), commit (snapshot), tag (label).
•   Make a commit manually with low-level commands.
•   Find which objects stay alive: branches, tags, HEAD (starting points).
•   See packing: Git compresses many objects to save space.
•   Match Git ideas to database ideas (identity, root set, versions, cleanup).
•   Use low-level commands to look at objects and their sizes.


Key Terms (Simple)
•   Object: a stored piece of data (blob, tree, commit, tag).
•   Hash: a 40-character code (hex). First 2 characters = folder name; remaining 38 = file name.
    This hash is the identity.
•   Loose object: one object = one file under `.git/objects` split by hash.
•   Pack file: many objects stored together in one compressed file.
•   Root (starting point): a branch or tag name that points to a commit.
•   HEAD: tells Git “use this branch” or “use this exact commit”.
•   Reflog: history of moves of HEAD (recent steps you took).


How a Loose Object Is Stored (Quick View)
When Git writes a new object it:

1. Builds the bytes: `type SPACE size NUL content`.
2. Compresses them with zlib.
3. Splits the hash: first 2 hex characters become a folder, last 38 become the file name.

Example: hash = `e5d3c4...` → file path: `.git/objects/e5/d3c4...`.
Reason: Splitting avoids too many files in one folder and makes lookup fast.


Prerequisites
•   Installed Git; you already know `add` / `commit` / simple `log`.


Git Object Database Structure (Overview)
Before starting, learn the main folders inside `.git`. Git is a small content-based store plus names
pointing to commits:



.git/
├─ HEAD                # Points to current branch ref or direct commit
(detached)
├─ config              # Repository configuration (not part of object graph)
├─ index               # Staging area (in-memory pre-tree; maps paths → blob
hashes + mode)
├─ objects/            # Object storage root
│ ├─ aa/bb...          # Loose objects (zlib compressed); first 2 hex chars =
dir, rest = filename
│ └─ pack/             # Packfiles (*.pack + *.idx) compressed & delta objects
(storage compaction)
├─ refs/               # Reachability roots (names → commit hashes)
│ ├─ heads/            # Branch references (e.g., main, featureX)
│ ├─ tags/             # Tag references (lightweight tag = direct file;
annotated tag = tag object)
│ └─ remotes/          # Remote-tracking branches
├─ logs/               # Reflogs (HEAD and refs change history = temporal
pointer events)
├─ hooks/              # Executable scripts (not part of object graph)
├─ info/               # Misc info (e.g., exclude patterns) – not objects
└─ packed-refs         # Consolidated refs when many exist (optimized lookup)

Component roles (simple view):

•   `objects/` (loose): one file per object (raw, never changed).
•   `objects/pack/`: many objects together (compressed, saves space).
•   `index`: staging area before writing a tree (next snapshot build list).
•   `refs/*` & `HEAD`: starting points that keep commits alive.
•   `logs/` (reflog): short history of pointer changes.
•   `packed-refs`: faster list of many names (combined file).

Loose vs packed:
•   Loose objects: written right away; one file per object. Easy to write, uses more files.
•   Packed objects: many objects merged; saves space by compression and storing differences.

Identity & navigation:

•   You find an object by its hash path.
•   From a commit: look at its tree → follow entries → reach blobs and sub-trees.
•   Git walks from branch/tag names through parent commits and trees to see what is kept.

Garbage collection:

•   Objects not reachable from any branch or tag (and not in recent reflog) can be removed by
    `git gc`.

This mental map will anchor the lab tasks that follow.


Step 0: Minimal Setup (Short Refresher)
Create an empty repository (we will emphasize objects, not branching strategies):

ACTION: run these commands

mkdir demo-odb

cd demo-odb

git init




Explanation: `.git` is our object database root. Everything we inspect lives under it.

Verify:

ACTION: run these commands

git status

Should say you are on an initial branch (often `main`) with no commits yet.

> Note: Your default branch name may be `main`, `master`, or a custom name depending on Git
version, global config (`init.defaultBranch`), or organizational templates. Adjust commands
accordingly (e.g., replace `main` with your branch name when reading refs).
Step 1: Seed Objects (Create Initial Snapshot)
Create files:

ACTION: run these commands

echo Hello > hello.txt

mkdir notes

echo Topic > notes/subject.txt

Stage and commit:

ACTION: run these commands

git add .

git commit -m "First commit"

Explanation: Staging saves file content as blob objects. Commit writes a tree (folder listing) and a
commit object pointing to that tree (and maybe a parent commit).

Check current commit hash:

ACTION: run these commands

git rev-parse HEAD

Record this hash (e.g., `a1b2c3...`). It identifies the commit by content.

HEAD: What You Are Looking At
`HEAD` tells Git “this is the branch or commit I am using now”.

Forms:

•   Symbolic: `.git/HEAD` says `ref: refs/heads/main` (points to a branch file that stores the
    commit hash).
•   Detached: `.git/HEAD` stores a commit hash directly (no branch name). Later that commit
    may be removed if no branch or tag points to it.



Important:

•   HEAD itself does not keep a commit alive; the branch or tag file does.
•   Changing HEAD (checkout/switch) changes which commit you see; old objects stay
    unchanged.
•   `git reflog show` lists recent HEAD moves (useful to recover).
Inspect HEAD and its target:

ACTION: run these commands

type .git/HEAD                     # shows either 'ref: refs/heads/main' or a raw
hash

git symbolic-ref HEAD              # resolves symbolic form, errors if detached

git rev-parse HEAD                 # always yields current commit hash

cat .git/refs/heads/main           # displays hash stored in branch reference (if
symbolic)

git reflog show                    # chronological list of HEAD positions (temporal
pointer history)

> Info: If your repository uses `master` or another name as the primary
branch, the path will be `refs/heads/master` (or that name). All examples
using `main` should be adapted to match your actual branch.

Detached demonstration (already used later): when you run `git checkout --detach <hash>`,
`.git/HEAD` changes to contain that hash directly—HEAD now points straight at a commit object;
if no ref later targets it, that commit can become a dangling (unreachable) object after garbage
collection grace period.




Concept: Identity
Git builds a hash like this: `SHA1(type + space + size + NUL + content)`.

Results:

•   If type changes, hash changes (blob vs commit with same content still different).
•   If content changes, new hash; old object stays.
•   Same file content in many commits uses one blob (deduplication).




Step 2: Inspect Objects


Show commit internals:
ACTION: run these commands

git cat-file -p HEAD

You will see lines like:

tree <treehash>
author ...
committer ...

First commit

Note the `tree` line; copy `<treehash>`.



Get commit type & size:

ACTION: run these commands

git cat-file -t HEAD

git cat-file -s HEAD

Inspect raw commit content:

ACTION: run these commands

git cat-file -p HEAD

Extract the tree hash from the first line.



Inspect tree object:

ACTION: run these commands

git cat-file -p <treehash>

Sample output entries:

100644 blob <blobhash1>            hello.txt
040000 tree <subtreehash>          notes

Each entry: `mode type hash filename` — acts like directory listing linking names to object
identities.



Inspect a blob (choose `hello.txt` hash):
ACTION: run these commands

git cat-file -p <blobhash1>

Expect output: `Hello`




Step 3: Manual Object Creation
We want to bypass Working Tree

ACTION: run these commands

echo Experimental | git hash-object --stdin

Hash only (no store): see the hash value.

ACTION: run these commands

echo Experimental | git hash-object -w --stdin

Store blob permanently (creates file under `.git/objects`).

Confirm presence:

ACTION: run these commands

ls .git/objects/*/* | Select-String (echo Experimental | git hash-object -w
--stdin)

Locate object file under `.git/objects/<first2>/<rest>`.




Step 4: Cascade: Change → New Blob → New Tree → New Commit
Change `hello.txt`:

ACTION: run these commands

echo "Hello World" > hello.txt

git add hello.txt

git commit -m "Update greeting"

Get new commit hash:

ACTION: run these commands
git rev-parse HEAD

Compare commit hash with previous: new file content → new blob → new tree → new commit.
Each layer points to the next. None are edited after creation.



Graph view:

ACTION: run these commands

git log --oneline --graph --decorate --all

Shows commit DAG edges.




Step 5: Reachability Roots & Unreachable Objects
Checkout previous commit:

ACTION: run these commands

git checkout --detach HEAD~1

Create file in detached state:

ACTION: run these commands

echo Detached > detached.txt

git add detached.txt

git commit -m "Detached commit"

Return to main branch:

ACTION: run these commands

git switch main

Detached commits: HEAD points straight to a commit. If later no branch or tag points to it, it can
be removed.

List heads and tags (roots):

ACTION: run these commands

ls .git/refs/heads
ls .git/refs/tags

Show reference contents:

ACTION: run these commands

type .git/refs/heads/main

Find dangling (unreachable) objects:

ACTION: run these commands

git fsck --dangling

These are like orphaned objects in an object DB eligible for garbage collection.




Step 6: Annotated Tag Object or Named Pointer
Create annotated tag:

ACTION: run these commands

git tag -a v1 -m "Version 1"

git show v1

Inspect tag type & content:

ACTION: run these commands

git rev-parse v1

git cat-file -t v1

git cat-file -p v1

Annotated tag is a name plus message that points to a commit.




Step 7: Object DB Mapping Table
Git                             Object DB Term                   Rationale

Hash                            Object ID                        Name made from content,
                                                                 does not change

Blob                            Data                             File contents only
Tree                             Folder                          List of names and hashes

Commit                           Snapshot                        Points to tree + parent
                                                                 commit(s)

Tag                              Named Label                     Human-friendly name +
                                                                 message

Branch ref                       Start Pointer                   Keeps commit reachable

Reflog entry                     Recent Move                     Records HEAD change

Pack file                        Compressed Group                Many objects stored together

Garbage Collection               Cleanup                         Removes unreachable
                                                                 objects




Step 8: Internal Structure & Misconceptions
•     Not a query engine: must walk parents and trees manually.
•     Immutability: objects never change after write.
•     History shape: commits link backward only (no cycles).
•     Blob has no filename inside; names live in trees.
•     GC does not edit commits; it only packs and deletes unreachable objects.




Step 9: Storage Inspection & Troubleshooting
Action                           Purpose                         Notes

`git cat-file -t <hash>`         Object type                     Ensures hash is correct &
                                                                 reachable

`git cat-file -s <hash>`         Object size (decompressed)      Useful for spotting large
                                                                 blobs

`git cat-file -p <hash>`         Pretty-print / decompress       Human-readable form
                                                                 (commit/tree/tag)

`git ls-tree <commit>`           List tree entries               Directory snapshot at commit

`git rev-list --objects          All reachable objects           Shows transitive closure
<commit>`                                                        (reachability set)
`git fsck --dangling`             Find unreachable objects     Potential garbage candidates

`git count-objects -v`            Loose vs packed stats        Storage health / compaction
                                                               info

`git gc --aggressive`             Force pack & cleanup         Demonstrates compaction
                                                               (delta compression)

`git verify-pack -v <packfile>`   Inspect pack contents        Shows object types, sizes,
                                                               deltas

`git reflog show`                 Temporal pointer history     Version chain events (expires
                                                               over time)




Step 10: Hash Identity Benefits & Trade-offs
Goal: See that same bytes → same hash (dedup) and changed bytes → new hash; note cost
(need to read file).

ACTION: run these commands

echo SAME > h1.txt

git hash-object -w h1.txt                     # store blob

echo SAME > h2.txt

git hash-object -w h2.txt                     # store second identical blob

git add h1.txt h2.txt

git commit -m "Add identical content files"

git ls-tree HEAD | Select-String h1.txt

git ls-tree HEAD | Select-String h2.txt               # hashes should match



# Change one file (new bytes, new hash)

echo CHANGED > h2.txt

git add h2.txt

git commit -m "Change h2.txt"

git ls-tree HEAD | Select-String h2.txt               # different blob hash now
Explanation:

•   Same content: Git reuses one blob (dedup) because hash is content‑based.
•   Different content: new blob object created; old blob still reachable through earlier commit.
•   Trade‑off: To make the hash, Git reads full file; big files cost more time.




Step 11: Delta Compression vs Plain Storage
Goal: Create many similar lines; see pack reduce size.

ACTION: run these commands

echo START > delta.txt

for ($i=1; $i -le 25; $i++) { echo "Line $i" >> delta.txt; git add
delta.txt; git commit -m "delta $i" }

git count-objects -v                    # shows many loose objects

git gc                                  # normal pack

git count-objects -v                    # loose count drops; packs appear

git verify-pack -v (ls .git/objects/pack/*.idx) | Select-String delta.txt

Explanation:

•   Pack file stores similar blobs efficiently (delta compression) like database compaction.
•   Objects themselves stay immutable; only storage representation changes.




Step 12: Roots Keep Commits Alive (Branch vs Tag)
Goal: Show commit stays via tag after branch deletion, then becomes dangling when tag
removed.

ACTION: run these commands

git checkout -b temproot

echo ROOT > root.txt

git add root.txt

git commit -m "Root commit"
git rev-parse HEAD                           # record commit R

git tag -a keepR -m "Keep R"

git switch main

git branch -D temproot                        # delete branch

type .git/refs/tags/keepR                     # tag still points to R

git fsck --dangling | Select-String root.txt             # should NOT show blob as
dangling

git tag -d keepR                              # remove tag root

git fsck --dangling | Select-String root.txt             # blob/commit may appear
dangling

Explanation:

•   Branch ref file deleted → branch root gone; tag kept commit reachable.
•   Removing tag removes last root; commit becomes unreachable (candidate for garbage
    collection later).




Step 13: Blob Life Cycle
Goal: Create a blob not in any commit; later attach it with a manual commit.

ACTION: run these commands

echo ORPHAN | git hash-object -w --stdin                # create loose blob only
(record hash B)

git fsck --dangling | Select-String ORPHAN              # should list blob hash B



# Make file with same content, stage, write tree & manual commit

echo ORPHAN > adopt.txt

git add adopt.txt

treehash=$(git write-tree)

commithash=$(echo "Adopt orphan" | git commit-tree $treehash)

git update-ref refs/heads/adopt $commithash

git fsck --dangling | Select-String ORPHAN              # blob should no longer be
listed

Explanation:

•   Blob alone = dangling (no path from any root).
•   After creating tree + commit and adding ref, blob becomes reachable.




Step 14: Reflog Time Travel & Recovery
Goal: Lose a commit tip, then recover using reflog.

ACTION: run these commands

echo ONE > travel.txt; git add travel.txt; git commit -m "Travel 1"

echo TWO > travel.txt; git add travel.txt; git commit -m "Travel 2"

echo THREE > travel.txt; git add travel.txt; git commit -m "Travel 3"

git rev-parse HEAD                              # record latest H3

git reset --hard HEAD~1                         # move branch back (dropping tip from
visible history)

git reflog show | Select-String Travel 3              # find entry number, e.g.
HEAD@{2}

git checkout HEAD@{1}                           # or appropriate index to reach lost
commit

git branch recovered                            # save recovered commit with new
branch

git switch recovered

Explanation:

•   Reflog keeps recent HEAD positions; even after reset you can recover.
•   Creating branch preserves the commit from future garbage collection.




Step 15: No Indexes – Text Search Walk
Goal: Search for a string; show Git scans history.

ACTION: run these commands
echo FINDME > find.txt

git add find.txt

git commit -m "Add find.txt"

echo CHANGE >> find.txt

git add find.txt

git commit -m "Update find.txt"

git log -S FINDME --oneline                    # string search across commits

git log -G CHANGE --oneline                    # regex search

Explanation:

•   `-S` and `-G` scan commit history without prebuilt content indexes.
•   Git reads diffs; no fast index structure like a database B‑Tree.
•   Simpler storage, slower large searches.



After finishing Steps 10–15 you have seen each concept by action (identity, compression, roots,
life cycle, temporal recovery, search mechanics).



<!-- Core Plumbing Commands moved to end as reference -->

Command                         Category                        Purpose

`git rev-parse HEAD`            Identity                        Resolve branch name to
                                                                commit hash

`git cat-file -t <hash>`        Inspection                      Show object type

`git cat-file -s <hash>`        Inspection                      Show decompressed size

`git cat-file -p <hash>`        Inspection                      Pretty print / decompress

`git ls-tree <commit>`          Structure                       List tree entries

`git rev-list --objects         Reachability                    All reachable objects
<commit>`

`git hash-object -w <file>`     Creation                        Store file as blob directly
`echo data                      git hash-object -w --stdin`    Creation

`git write-tree`                Creation                       Make tree from index

`echo "msg"                     git commit-tree <treehash>`    Creation

`git update-ref                 Roots                          Attach commit to branch
refs/heads/manual
<commithash>`

`git tag -a vX <commithash> -   Roots                          Create annotated tag
m "Release"`

`git fsck --dangling`           Integrity                      List unreachable objects

`git count-objects -v`          Storage                        Loose vs packed stats

`git gc --aggressive`           Storage                        Pack & compress objects

`git verify-pack -v             Storage                        Inspect pack entries
.git/objects/pack/*.idx`

`git reflog show`               Temporal                       HEAD move history




Step 16: Manual Commit Construction
Goal: Build a commit without high-level `git commit`.

ACTION: run these commands

# 1. Create blob

echo Manual > manual.txt

git hash-object -w manual.txt           # outputs <blobhash>



# 2. Stage and write tree

git add manual.txt

treehash=$(git write-tree)

echo $treehash
# 3. Create commit manually (no parent)

commithash=$(echo "Manual root" | git commit-tree $treehash)

echo $commithash



# 4. Attach to a ref

git update-ref refs/heads/manual $commithash



# 5. Inspect

git cat-file -p $commithash

git ls-tree $commithash

Before step 4 the commit is invisible to `git log` because no branch points to it.




Step 17: Pack File Exploration


Goal: Create many similar commits then pack. See Compression & Delta

ACTION: run these commands

for ($i=1; $i -le 20; $i++) { echo $i >> seq.txt; git add seq.txt; git
commit -m "seq $i" }

git count-objects -v                     # Many loose objects

git gc --aggressive                      # Force packing

git count-objects -v                     # Loose count drops; pack appears

ls .git/objects/pack

git verify-pack -v (ls .git/objects/pack/*.idx)

Observe smaller sizes and possible deltas for similar blobs.
Step 18: Sample Object Outputs
Commit sample:

tree <treehash>
author Jane Doe <jane@example.com> 1732200000 +0000
committer Jane Doe <jane@example.com> 1732200000 +0000

First commit

Tree sample:

100644 blob <blobHelloHash>          hello.txt
040000 tree <notesTreeHash>          notes

Blob sample:

Hello World




Step 19: Dedup Identical Files
Goal: Show one blob stored for identical content.

ACTION: run these commands

echo DATA > a.txt

echo DATA > b.txt

git add a.txt b.txt

git commit -m "Add two identical files"

git ls-tree HEAD | Select-String a.txt

git ls-tree HEAD | Select-String b.txt

Compare blob hashes: they should be identical. Change one file:

ACTION: run these commands

echo CHANGED > b.txt

git add b.txt

git commit -m "Change b.txt"

git ls-tree HEAD | Select-String b.txt

Now blob hash for `b.txt` differs (new content). Demonstrates dedup.
Step 20: Same Name, Same Content
Goal: No New Object - Show that overwriting a file path with identical content produces no new
blob, tree, or commit.

ACTION: run these commands

echo SAMPLE > single.txt

git add single.txt

git commit -m "Add single.txt"

git ls-tree HEAD | Select-String single.txt            # note blob hash H1



# Overwrite with SAME content

echo SAMPLE > single.txt            # same bytes again

git add single.txt                  # stage (no change)

git status                          # should say: nothing to commit, working tree
clean

git ls-tree HEAD | Select-String single.txt            # still blob hash H1

Explanation:

•   You cannot have two files with the same name in one tree; the path is a unique key.
•   Writing the same bytes yields the same blob hash; Git detects no change, so no new tree or
    commit is created.
•   Attempting `git commit` does nothing because the index matches the last commit.




Step 21: Same Name, Different Content
Goal: New Blob & Tree Entry - Overwriting the same path with different bytes creates a new
blob and (if committed) a new tree and commit.

ACTION: run these commands

# Starting from previous state where single.txt exists

git rev-parse HEAD                  # record commit C1
git ls-tree HEAD | Select-String single.txt              # blob hash H1



# Change content

echo CHANGED > single.txt

git add single.txt

git commit -m "Modify single.txt"                       # creates new commit C2

git ls-tree HEAD | Select-String single.txt              # blob hash H2 (different)

git diff C1..HEAD -- single.txt                          # shows content difference

Explanation:

•   New file bytes → new blob object (hash H2) written under `.git/objects`.
•   New tree written referencing H2 instead of H1.
•   New commit references the new tree. Old blob H1 still exists and remains reachable via
    parent commit C1.



Key Point: Path names are unique; changing content under the same name either reuses the
existing blob (identical content) or introduces a new blob (different content). There is never
“two files with the same name” simultaneously—only successive versions.




Step 22: Rename vs Edit Comparison
Goal: Show rename keeps blob hash; edit changes it.

ACTION: run these commands

echo Hello > rename.txt

git add rename.txt

git commit -m "Add rename.txt"

git ls-tree HEAD | Select-String rename.txt

# Rename only

git mv rename.txt renamed.txt

git commit -m "Rename file"
git ls-tree HEAD | Select-String renamed.txt

# Edit content

echo HelloAgain > renamed.txt

git add renamed.txt

git commit -m "Edit renamed.txt"

git ls-tree HEAD | Select-String renamed.txt

Compare blob hashes: first two commits show same hash (rename only), third commit shows
new blob hash (content changed). Demonstrates tree vs blob change.




Step 23: Simple Reflog Time Travel
Goal: Move back to a previous HEAD position.

ACTION: run these commands

echo Line1 >> travel.txt; git add travel.txt; git commit -m "Travel 1"

echo Line2 >> travel.txt; git add travel.txt; git commit -m "Travel 2"

echo Line3 >> travel.txt; git add travel.txt; git commit -m "Travel 3"

git reflog show

# Choose an earlier entry, e.g. HEAD@{2}

git checkout HEAD@{2}

type travel.txt

# Return to latest branch tip

git switch main

Shows temporal pointer history and restoration.




Step 24: Merge Conflict Demo (Optimistic Concurrency)
Goal: Two branches edit same line; resolve conflict.

ACTION: run these commands
echo Start > conflict.txt

git add conflict.txt

git commit -m "Base"

git branch featureA

git branch featureB

git switch featureA

echo A > conflict.txt

git add conflict.txt

git commit -m "Feature A change"

git switch featureB

echo B > conflict.txt

git add conflict.txt

git commit -m "Feature B change"

git switch main

git merge featureA

git merge featureB        # Expect conflict

Open `conflict.txt`, resolve manually (choose A, B, or combine), then:

ACTION: run these commands

git add conflict.txt

git commit -m "Resolve conflict"

Demonstrates optimistic concurrency via merge, not locking.
Core Plumbing Commands (Reference)
Command                         Category                      Purpose

`git rev-parse HEAD`            Identity                      Resolve branch name to
                                                              commit hash

`git cat-file -t <hash>`        Inspection                    Show object type

`git cat-file -s <hash>`        Inspection                    Show decompressed size

`git cat-file -p <hash>`        Inspection                    Pretty print / decompress

`git ls-tree <commit>`          Structure                     List tree entries

`git rev-list --objects         Reachability                  All reachable objects
<commit>`

`git hash-object -w <file>`     Creation                      Store file as blob directly

`echo data                      git hash-object -w --stdin`   Creation

`git write-tree`                Creation                      Make tree from index

`echo "msg"                     git commit-tree <treehash>`   Creation

`git update-ref                 Roots                         Attach commit to branch
refs/heads/manual
<commithash>`

`git tag -a vX <commithash> -   Roots                         Create annotated tag
m "Release"`

`git fsck --dangling`           Integrity                     List unreachable objects

`git count-objects -v`          Storage                       Loose vs packed stats

`git gc --aggressive`           Storage                       Pack & compress objects

`git verify-pack -v             Storage                       Inspect pack entries
.git/objects/pack/*.idx`

`git reflog show`               Temporal                      HEAD move history
REMEMBER

•   Start from a root (branch/tag) and walk commits → tree(s) → blobs.
•   HEAD moves do not delete objects; removing roots makes objects collectible.
•   Save interesting detached commits by creating a branch before they expire.
