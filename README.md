# BLAST File Transfer Protocol over UDP
**Course:** CSc 412 — Computer Networks (Fall 2026)  
**Team:** Isaac Amos & Munif Wahid  

Reliable blast-oriented file transfer protocol built in C over POSIX UDP sockets.

## Build & Test
    make        # builds ./sender and ./receiver (both link garbler.c)
    make test   # builds, then runs the automated correctness suite

## Usage
Start the receiver first (`output_dir` must differ from the source directory). The receiver's optional drop rate runs its own control replies (`FILE_HDR_ACK`, `REC_MISS`) through `garbler` to test bidirectional packet loss:

    ./receiver <port> <output_dir> [drop_rate_percent]
    ./sender <receiver_ip> <port> <file_path> <record_size: 256|512|1024> <blast_size_M> <drop_rate_percent>

## Receiver Design (`receiver.c`)
| Phase | Behaviour |
| :--- | :--- |
| `WAIT_HDR` | Waits for `FILE_HDR`, validates record size, $M$, and filename, allocates the blast buffer ($M \times \text{record\_size}$), and replies `FILE_HDR_ACK`. Re-ACKs duplicate `FILE_HDR` packets. |
| `TRANSFER` | Copies `DATA` records into the blast buffer and marks a received bitmap. On `IS_BLAST_OVER(b)`, replies `REC_MISS` with missing IDs (capped at 509 IDs to fit the 2048-byte receive buffer). Writes completed blasts sequentially to disk and advances to `b + 1`. |
| `CLOSING` | Lingers on a `select()` timer (100 ms tick) to re-answer retransmitted `IS_BLAST_OVER` polls and exits cleanly after 3 s of silence even if all `DISCONNECT` packets are lost. |

## Test & Benchmark Scripts
| Script | Purpose |
| :--- | :--- |
| `tests/correctness.sh` | Runs 25 sender-to-receiver transfers verified via `cmp`/`md5` across empty, sub-record, exact-blast, and uneven-tail files, all record sizes, $M \in \{1, 16, 17, 512\}$, 1–30% loss, bidirectional control loss, and 10–15 MB files. |
| `tests/closing_timer_test.py` | Verifies selective repeat, duplicate `FILE_HDR` re-ACKs, stale/junk packet filtering, `REC_MISS` capping, and closing timer linger behavior. |
| `tests/plot_results.py` | Generates throughput vs. loss rate plots and Markdown summary tables (`mean`/`std`/`min`/`max`) from CSV logs (`loss_pct,throughput_mbps[,record_size]`). |
| `benchmark.sh` | Runs 5-trial automated sweeps across 0%, 1%, 5%, 10%, 20%, and 30% packet loss on 12 MB files. |
