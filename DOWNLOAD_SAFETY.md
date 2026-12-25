# How downloads and extracted files are protected (v1.8.0)

This page describes what suso does with the files that it downloads and extracts.
It applies to `suso export get`, `suso export download`, `suso export extract`,
`suso paradata get` and `suso backup`. `unzipto()` means exactly the folder that
you name.

## New in v1.8.0

- Without `replace`, `suso export get` stops before the server starts to work
  when the output file already exists. A session with `insecure` is refused at
  that point too, because downloads need verified HTTPS. A missing output folder
  is created.
- Up to three failed status checks in a row are tolerated while the server
  prepares an export. If the export fails, the server's reason is shown.
- If a download fails, the message gives the job number and the command that
  downloads the finished job again.
- A problem with a file or folder on your own computer, such as a full disk, a
  missing folder or a file that is open elsewhere, is reported as
  `Local file error:` with the name of the file. It is no longer reported as a
  problem of the network.
- An existing file that is read-only stops the paradata commands with r(603)
  before any work, also with `replace`. A page that was finished but could not
  replace the old one is kept beside it as `<name>.new.html`.
- `replace` does not replace a back-check list that already holds results.
- `suso backup` names every item that failed or was cut, on the screen, in
  `r(scope)` and in `backup_status.txt`.
- Extraction keeps fewer journal files, so archives with many files are
  extracted faster.
- Archives with standard ZIP encryption (ZipCrypto) can be extracted. AES
  encryption is not supported; use another program for such archives.

## Where time is spent

Normal polling shows queued, preparing, or ready for download, together with
elapsed time. It does not invent
a smooth overall percentage from the server's resettable progress value. Use
`suso export status, id(...) verbose` for the raw server diagnostic;
`r(progress)` is unchanged. File downloading starts after preparation completes.

The [official export handler](https://github.com/surveysolutions/surveysolutions/blob/b60de19d841703284c312ca783c9718301bbb158/src/Services/Export/WB.Services.Export/ExportProcessHandlers/Implementation/ExportProcessHandler.cs)
feeds multiple stages into the same progress field, and
[event preparation](https://github.com/surveysolutions/surveysolutions/blob/b60de19d841703284c312ca783c9718301bbb158/src/Services/Export/WB.Services.Export/Events/EventsProcessor.cs)
can report 100 before export-file creation. The public endpoint does not expose
a stage field from which a reliable overall percentage could be calculated.
These sources explain a reset; other server versions can differ.

Every journal update during extraction is a new numbered JSON snapshot,
atomically published after forcing and closing it. Recovery uses
the highest complete numbered snapshot; unfinished `.next` files are not
committed snapshots. No mutable latest-journal pointer is required.
Atomic renames retry access-denied errors at most five times, waiting a total
of 1.55 seconds. Data, latest-manifest, rollback and archive publication use
the same bounded retry. Persistent permission failures still stop; no prior
target is deleted to make a rename succeed. Rollback skips replacement when
the original file already remains unchanged. Extraction to a network drive was
not tested.

An export has three separate stages: the server prepares the archive, the
client transfers it, and the client verifies/extracts it. Reusing HTTP clients
allows connections to be reused across requests. Quick jobs are checked after
1, 2 and 5 seconds before settling at the requested polling interval. These
changes reduce connection setup and avoid a fixed ten-second first wait; they
do not increase your server's export capacity or internet bandwidth.

The commands report preparation, download and extraction time separately.
`r(prepare_seconds)` includes API and polling time, `r(download_seconds)` covers
the transfer operation, and `r(unzip_seconds)` covers verification/extraction.
Preparation and extraction measurements use Stata's whole-second clock.
The preparation budget is checked between API calls; a call already in flight
is bounded separately by `readtimeout()`.

The HTTP connection reuse follows Java's supported immutable-client model.
See the [Java 11 HttpClient documentation](https://docs.oracle.com/en/java/javase/11/docs/api/java.net.http/java/net/http/HttpClient.html).
Proxy-authenticated clients are not cached. No request passwords or tokens are
stored in the shared client cache.

## How the files are protected

1. A download streams to a temporary file beside the intended destination.
   Its bytes are hashed while they arrive. Unexpected status codes, empty or
   truncated downloads, and structurally invalid ZIP archives are rejected.
2. A successful replacement preserves an independent copy of the previous file
   before publishing the new one. `r(backup)` reports that copy. Failed transfers
   leave the existing file intact. If atomic replacement is unsupported, use
   a new `saving()` filename; the existing file is not replaced using a weaker
   fallback. Preserving an existing large file takes additional disk space and
   copying time.
3. Extraction takes place in private staging inside the requested folder.
   Every archive file must pass size and CRC checks before installation;
   SHA-256 hashes are recorded. A corrupt later archive entry cannot cause
   earlier entries to be installed.

**Files are installed into the exact requested directory.** For example,
`unzipto("C:/survey/pull_1")` keeps data and `Questionnaire/Preview/...` under that
folder, so relative report paths work. Unrelated files remain in place.
Prior versions of replaced files are kept under `.suso-backups` inside the same
directory, with the run's backup path returned in `r(unzip_backup)`. The original
ZIP is retained and protected from being overwritten by its own contents.

Each file is published atomically. A handled publication failure triggers
rollback of previously installed files. An interruption or unresolved rollback
retains recovery material and a blocking transaction marker; the error reports
its location. Do not remove that marker or backup material before recovery.
This does not provide an atomic snapshot of the whole folder to other programs
reading while an extraction is installing its files.

Full-workspace `suso backup` allocates a fresh child directory inside the requested
root for each run. `r(root)` records that root and `r(dir)` the child directory.
Previously saved questionnaire and workspace snapshots are retained.
`backup_status.txt` remains INCOMPLETE until the run finishes, then records
COMPLETE or PARTIAL (something failed), and a line LIMITED when a list was cut
by `maxrows()`. `r(complete)` reports whether all requested operations finished
without a reported failure; `r(scope)` says which lists were cut.

Archive paths that escape the destination, symbolic links and conflicting file
names are rejected. This includes names that would collide on Windows even if
the archive was downloaded on another operating system.

Downloads require HTTPS with certificate and hostname verification. An
HTTPS-to-HTTP redirect is rejected, and authorization is not forwarded to an
unrelated origin. `insecure` cannot be used for file downloads. If a corporate
proxy requires its certificate authority, install that CA in Stata's Java trust
store as described in the README. There is no silent TLS fallback.

Only transient GET responses are eligible for bounded automatic retries.
Timeout, security, local-disk and permission failures are reported for you to
resolve. POST/PATCH/DELETE requests are not automatically repeated. If a
completed export cannot be downloaded, the error gives its JobId and a command
to retry that existing job without creating another export.

## Check a completed pull

For example, after your normal server configuration:

```stata
suso export get, type(STATA) saving("C:/survey/pull_20260905.zip") ///
    unzipto("C:/survey/pull_20260905")
return list
```

Add your usual questionnaire, version, status and date filters. The sample
paths are new paths; no `replace` is needed. To deliberately replace an archive,
add `replace`; the previous copy's path is then reported in `r(backup)`.

Each completed extraction records the names, byte counts and SHA-256 hashes of
that archive's files. `r(manifest)` returns its per-run record under
`.suso-manifests`; `.suso-manifest.json` is the latest record. Later, check the
latest extraction for missing or modified files offline:

```sh
python tools/verify_download.py "C:/survey/pull_20260905"
```

You may also pass the exact `r(manifest)` file path to check a particular run.
Version 2 manifests cover the recorded archive files; unrelated ZIPs, paradata,
reports and other files in the same folder are left alone and do not cause a
false verification failure. Intentional changes to a recorded file are still
reported. Legacy version 1 manifests continue to verify the entire isolated
folder. The downloaded archive's SHA-256 is returned in `r(sha256)`; on Windows,
`certutil -hashfile FILE SHA256` can independently calculate it for comparison.

## Extract an archive again without downloading it

If an archive was downloaded but its extraction stopped, extract the file that
you already have:

```stata
suso export extract, file("C:/survey/pull_20260905.zip") unzipto("C:/survey/pull_20260905")
return list
```

This is local. It does not contact the server and leaves the data in memory
unchanged. It uses the export password from `suso config, exportpw()` or
`unzipw()` when the archive has one. Files that are replaced are kept under
`.suso-backups`. A second export is not needed.

These checks establish the integrity of the files received and later retained.
They do not prove that the server included every record: questionnaire/version,
status/date filters and the server's export contents still determine the data
scope. A local manifest is an integrity record, not a digital signature. No
client can guarantee against all hardware failures or concurrent external edits.

## Validation status

Tested with licensed StataNow 19.5 on Windows against a local HTTPS server with
made-up archives, including damaged, encrypted and very large ones. A download from a real server, network
drives and other operating systems were not tested.
