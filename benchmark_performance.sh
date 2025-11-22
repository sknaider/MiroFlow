#!/bin/bash
# Performance Benchmark Script for MiroFlow Optimizations
# Tests baseline vs optimized configuration

set -e

echo "========================================="
echo "MiroFlow Performance Benchmark"
echo "Hardware: RTX 5090 + Ryzen 9 9950 + 128GB RAM"
echo "========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${RED}ERROR: .env file not found${NC}"
    echo "Please copy .env.optimized to .env and configure your API keys"
    echo "  cp .env.optimized .env"
    echo "  # Edit .env and add your API keys"
    exit 1
fi

# Check if required API keys are set
source .env
if [ -z "$OPENROUTER_API_KEY" ] && [ -z "$OPENAI_API_KEY" ] && [ -z "$ANTHROPIC_API_KEY" ]; then
    echo -e "${RED}ERROR: No API keys configured${NC}"
    echo "Please add at least one API key to .env:"
    echo "  - OPENROUTER_API_KEY, or"
    echo "  - OPENAI_API_KEY, or"
    echo "  - ANTHROPIC_API_KEY"
    exit 1
fi

# Function to run benchmark
run_benchmark() {
    local config=$1
    local label=$2
    local num_tasks=$3

    echo -e "${YELLOW}Testing: $label${NC}"
    echo "  Config: $config"
    echo "  Tasks: $num_tasks"
    echo ""

    # Create output directory
    mkdir -p logs/benchmark_comparison

    # Run benchmark and capture time
    start_time=$(date +%s)

    uv run python main.py benchmark \
        --config_file_name=$config \
        benchmark.execution.max_tasks=$num_tasks \
        output_dir=logs/benchmark_comparison/${label}_$(date +%Y%m%d_%H%M%S) \
        2>&1 | tee logs/benchmark_comparison/${label}_output.log

    end_time=$(date +%s)
    elapsed=$((end_time - start_time))

    echo ""
    echo -e "${GREEN}✓ Completed in ${elapsed}s ($(date -u -d @${elapsed} +"%M:%S"))${NC}"
    echo "$elapsed" > logs/benchmark_comparison/${label}_time.txt
    echo ""
}

# Function to display system info
show_system_info() {
    echo "========================================="
    echo "System Information"
    echo "========================================="

    # CPU info
    echo "CPU:"
    lscpu | grep "Model name" | sed 's/Model name://g' | xargs
    lscpu | grep "^CPU(s):" | sed 's/CPU(s)://g' | xargs echo "  Threads:"

    # RAM info
    echo ""
    echo "RAM:"
    free -h | grep "Mem:" | awk '{print "  Total: "$2", Available: "$7}'

    # GPU info
    echo ""
    echo "GPU:"
    if command -v nvidia-smi &> /dev/null; then
        nvidia-smi --query-gpu=name,memory.total --format=csv,noheader | sed 's/^/  /'
    else
        echo "  nvidia-smi not found"
    fi

    echo ""
    echo "========================================="
    echo ""
}

# Function to monitor resources
monitor_resources() {
    echo "Starting resource monitoring..."
    echo "Logging to: logs/benchmark_comparison/resource_usage.log"

    # Monitor in background
    (
        while true; do
            timestamp=$(date "+%Y-%m-%d %H:%M:%S")
            cpu_usage=$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}')
            mem_usage=$(free | grep Mem | awk '{print ($3/$2) * 100.0}')

            if command -v nvidia-smi &> /dev/null; then
                gpu_usage=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits)
                gpu_mem=$(nvidia-smi --query-gpu=utilization.memory --format=csv,noheader,nounits)
                echo "$timestamp,CPU:${cpu_usage}%,MEM:${mem_usage}%,GPU:${gpu_usage}%,GMEM:${gpu_mem}%" >> logs/benchmark_comparison/resource_usage.log
            else
                echo "$timestamp,CPU:${cpu_usage}%,MEM:${mem_usage}%" >> logs/benchmark_comparison/resource_usage.log
            fi

            sleep 5
        done
    ) &

    MONITOR_PID=$!
    echo "Monitor PID: $MONITOR_PID"
}

# Function to stop monitoring
stop_monitoring() {
    if [ ! -z "$MONITOR_PID" ]; then
        echo "Stopping resource monitor..."
        kill $MONITOR_PID 2>/dev/null || true
    fi
}

# Trap to ensure monitoring stops on exit
trap stop_monitoring EXIT

# Main benchmark logic
main() {
    # Show system info
    show_system_info

    # Ask user for number of tasks
    echo "How many tasks would you like to test?"
    echo "  Recommended: 10 for quick test, 50 for comprehensive test"
    read -p "Number of tasks (default: 10): " num_tasks
    num_tasks=${num_tasks:-10}

    echo ""
    echo "Select benchmark to run:"
    echo "  1) Quick comparison (baseline vs optimized)"
    echo "  2) Baseline only"
    echo "  3) Optimized only"
    read -p "Choice (default: 1): " choice
    choice=${choice:-1}

    echo ""
    echo "========================================="
    echo "Starting Benchmark"
    echo "========================================="
    echo ""

    # Start resource monitoring
    monitor_resources

    case $choice in
        1)
            echo "Running BASELINE configuration..."
            run_benchmark "agent_gaia-validation" "baseline" $num_tasks

            sleep 5

            echo "Running OPTIMIZED configuration..."
            run_benchmark "agent_gaia-validation-optimized" "optimized" $num_tasks

            # Compare results
            echo ""
            echo "========================================="
            echo "Results Comparison"
            echo "========================================="

            if [ -f logs/benchmark_comparison/baseline_time.txt ] && [ -f logs/benchmark_comparison/optimized_time.txt ]; then
                baseline_time=$(cat logs/benchmark_comparison/baseline_time.txt)
                optimized_time=$(cat logs/benchmark_comparison/optimized_time.txt)

                improvement=$(echo "scale=2; (($baseline_time - $optimized_time) / $baseline_time) * 100" | bc)
                speedup=$(echo "scale=2; $baseline_time / $optimized_time" | bc)

                echo "Baseline:  ${baseline_time}s ($(date -u -d @${baseline_time} +"%M:%S"))"
                echo "Optimized: ${optimized_time}s ($(date -u -d @${optimized_time} +"%M:%S"))"
                echo ""
                echo -e "${GREEN}Improvement: ${improvement}%${NC}"
                echo -e "${GREEN}Speedup: ${speedup}x${NC}"
            fi
            ;;
        2)
            run_benchmark "agent_gaia-validation" "baseline" $num_tasks
            ;;
        3)
            run_benchmark "agent_gaia-validation-optimized" "optimized" $num_tasks
            ;;
        *)
            echo "Invalid choice"
            exit 1
            ;;
    esac

    # Stop monitoring
    stop_monitoring

    echo ""
    echo "========================================="
    echo "Benchmark Complete!"
    echo "========================================="
    echo "Results saved to: logs/benchmark_comparison/"
    echo ""
    echo "To analyze resource usage:"
    echo "  cat logs/benchmark_comparison/resource_usage.log"
    echo ""
}

# Run main function
main
