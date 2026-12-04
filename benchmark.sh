#!/bin/bash
set -e
RECEIVER_IP=${1:-"127.0.0.1"}
PORT=${2:-8080}
TEST_FILE="test_12mb.bin"
BLAST_SIZE=256
OUT_CSV="benchmark_results.csv"
RECV_DIR="bench_recv_out"

mkdir -p "$RECV_DIR"
if [ ! -f "$TEST_FILE" ]; then
    dd if=/dev/urandom of="$TEST_FILE" bs=1M count=12 status=none
fi

echo "record_size,loss_pct,run,packets_sent,packets_dropped,records_resent,elapsed_sec,throughput_mbps" > "$OUT_CSV"

for REC_SIZE in 256 512 1024; do
    for LOSS in 0 1 5 10 20 30; do
        for RUN in 1 2 3; do
            rm -f "$RECV_DIR/$TEST_FILE"
            ./receiver "$PORT" "$RECV_DIR" > /dev/null 2>&1 &
            RECV_PID=$!
            sleep 0.05

            OUTPUT=$(./sender "$RECEIVER_IP" "$PORT" "$TEST_FILE" "$REC_SIZE" "$BLAST_SIZE" "$LOSS")
            kill "$RECV_PID" 2>/dev/null || true
            wait "$RECV_PID" 2>/dev/null || true

            SENT=$(echo "$OUTPUT" | awk '/Packets Sent/ {print $4}')
            DROPPED=$(echo "$OUTPUT" | awk '/Packets Dropped/ {print $4}')
            RESENT=$(echo "$OUTPUT" | awk '/Records Resent/ {print $4}')
            TIME=$(echo "$OUTPUT" | awk '/Elapsed Time/ {print $4}')
            SPEED=$(echo "$OUTPUT" | awk '/Throughput/ {print $3}')

            echo "${REC_SIZE},${LOSS},${RUN},${SENT},${DROPPED},${RESENT},${TIME},${SPEED}" >> "$OUT_CSV"
            echo "rec=${REC_SIZE} loss=${LOSS}% run=${RUN}/3 -> ${SPEED} MB/s (resent=${RESENT})"
        done
    done
done

rm -rf "$RECV_DIR" "$TEST_FILE"
echo "Done! Results saved to $OUT_CSV"
