# 🚀 Quick Start: Optimized Configuration

> **Hardware:** RTX 5090 + Ryzen 9 9950 + 128GB RAM

## ⚡ 3-Step Setup

### 1. Configure Environment

```bash
cp .env.optimized .env
# Edit .env and add your API keys (OPENROUTER_API_KEY, OPENAI_API_KEY, etc.)
```

### 2. Test with Small Benchmark

```bash
# Run optimized configuration on 10 tasks
uv run python main.py benchmark \
  --config_file_name=agent_gaia-validation-optimized \
  benchmark.execution.max_tasks=10
```

### 3. Run Performance Comparison

```bash
# Compare baseline vs optimized
./benchmark_performance.sh
```

## 📊 What's Optimized?

| Setting | Before | After | Impact |
|---------|--------|-------|--------|
| `max_concurrent` | 10 | 24 | ~2.4x faster |
| `MAX_CONCURRENT_REQUESTS` | 25 | 50 | ~2x faster |
| Tool calls per turn | 10 | 12 | Better utilization |
| Max turns | 20 | 25 | More complex reasoning |

## 📁 New Files

- **.env.optimized** - Optimized environment variables
- **config/benchmark/gaia-validation-optimized.yaml** - Optimized benchmark config
- **config/agent_gaia-validation-optimized.yaml** - Optimized agent config
- **OPTIMIZATION_GUIDE_RTX5090.md** - Detailed optimization guide
- **benchmark_performance.sh** - Performance testing script

## 🎯 Expected Results

**With 100 tasks:**
- **Before:** ~45 minutes
- **After:** ~19 minutes
- **Improvement:** 58% faster

**Resource Usage:**
- **CPU:** 31% → 75% utilization
- **RAM:** ~10GB → ~25GB
- **GPU:** 0% (unless running local models)

## 📖 Full Documentation

See **OPTIMIZATION_GUIDE_RTX5090.md** for:
- Detailed explanations
- Local GPU inference setup
- System-level optimizations
- Troubleshooting guide

## ⚠️ Important Notes

1. **API Rate Limits:** With 50 concurrent requests, you may hit API tier limits
   - Monitor your API dashboard
   - Adjust `MIROFLOW_MAX_API_REQUESTS` if needed

2. **Network Stability:** Use wired connection for best results

3. **Cost Monitoring:** Higher concurrency = more API calls
   - Consider running MiroThinker locally to reduce costs

## 🔧 Fine-Tuning

Adjust these in `.env` based on your needs:

```bash
# Conservative (avoid rate limits)
MIROFLOW_MAX_API_REQUESTS=30
MIROFLOW_MAX_CONCURRENT=16

# Balanced (recommended)
MIROFLOW_MAX_API_REQUESTS=50
MIROFLOW_MAX_CONCURRENT=24

# Aggressive (maximum performance)
MIROFLOW_MAX_API_REQUESTS=75
MIROFLOW_MAX_CONCURRENT=28
```

## 📞 Support

- Issues: https://github.com/MiroMindAI/MiroFlow/issues
- Discord: https://discord.com/invite/GPqEnkzQZd
