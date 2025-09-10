# Segmentation Fault Fixes for Forem

This document outlines the fixes implemented to resolve Ruby segmentation faults and worker crashes in the Forem application.

## Problem Summary

The application was experiencing segmentation faults with the following symptoms:
- `EXC_BAD_ACCESS` with `KERN_INVALID_ADDRESS` errors
- "Multi-threaded process forked" crashes
- Puma worker processes crashing and restarting
- Memory access violations in Ruby processes

## Root Causes Identified

1. **Ruby Version Mismatch**: System Ruby 2.6.10 was being used instead of project Ruby 3.2.9
2. **Fork Safety Issues**: Multi-threaded processes being forked without proper cleanup
3. **Memory Management**: Insufficient garbage collection and memory fragmentation
4. **Connection Pool Issues**: Database and Redis connections not properly managed across forks

## Fixes Implemented

### 1. Ruby Version Management

**Files Added:**
- `bin/check-ruby-version` - Script to verify correct Ruby version
- `bin/setup-rbenv` - Script to configure rbenv properly
- `bin/safe-start` - Wrapper script for safe application startup

**What it fixes:**
- Ensures the correct Ruby version (3.2.9) is used
- Prevents version-related segfaults and compatibility issues
- Provides clear error messages when version is incorrect

### 2. Puma Configuration Improvements

**File Modified:** `config/puma.rb`

**Changes:**
- Added `before_fork` hook to clean up connections and run GC
- Enhanced `on_worker_boot` with additional safety measures
- Proper database connection cleanup before forking
- Forced garbage collection and heap compaction

**What it fixes:**
- Prevents "multi-threaded process forked" errors
- Reduces memory fragmentation before worker creation
- Ensures clean worker process initialization

### 3. Memory Management Configuration

**File Added:** `config/initializers/memory_management.rb`

**Features:**
- Conservative Ruby GC settings for stability
- Memory usage monitoring in development
- Proper signal handling for graceful shutdowns
- Connection pool management for ActiveRecord and Redis

**What it fixes:**
- Prevents memory buildup that leads to segfaults
- Provides early warning for high memory usage
- Ensures proper cleanup on process termination

### 4. Sidekiq Stability Improvements

**File Modified:** `config/initializers/sidekiq.rb`

**Changes:**
- Enhanced Redis connection pool configuration
- Added TCP keepalive for dead connection detection
- Improved connection timeout settings

**What it fixes:**
- Prevents Redis connection-related crashes
- Improves background job stability
- Reduces connection pool exhaustion

## Usage Instructions

### Initial Setup

1. **Configure rbenv (one-time setup):**
   ```bash
   ./bin/setup-rbenv
   ```

2. **Restart your terminal** or source your profile:
   ```bash
   source ~/.zshrc  # or ~/.bashrc
   ```

### Daily Development

1. **Always start with the safe wrapper:**
   ```bash
   ./bin/safe-start server    # Start Rails server
   ./bin/safe-start console   # Start Rails console
   ./bin/safe-start sidekiq   # Start Sidekiq worker
   ./bin/safe-start foreman   # Start with Foreman
   ```

2. **Check Ruby version anytime:**
   ```bash
   ./bin/check-ruby-version
   ```

### Environment Variables Set by safe-start

The safe start script automatically sets these stability-focused environment variables:

- `RUBY_GC_HEAP_GROWTH_FACTOR=1.1` - Conservative heap growth
- `RUBY_GC_HEAP_GROWTH_MAX_SLOTS=10000` - Limit heap expansion
- `RUBY_GC_MALLOC_LIMIT=16000000` - Memory allocation limits
- `WEB_CONCURRENCY=1` - Single worker for testing (increase after stability confirmed)
- `RAILS_MAX_THREADS=3` - Reduced thread count to minimize fork issues

## Monitoring and Debugging

### Memory Usage Monitoring

In development mode, the application now logs memory usage warnings when heap usage exceeds 80%.

### Crash Report Analysis

If segfaults still occur, check:
1. `~/Library/Logs/DiagnosticReports/ruby-*.ips` for crash reports
2. Rails logs for memory warnings
3. Ensure correct Ruby version with `./bin/check-ruby-version`

### Performance Tuning

After confirming stability, you can gradually increase:
- `WEB_CONCURRENCY` (number of Puma workers)
- `RAILS_MAX_THREADS` (threads per worker)
- Ruby GC parameters for better performance

## Testing the Fixes

1. **Start the application:**
   ```bash
   ./bin/safe-start server
   ```

2. **Monitor for crashes:**
   - Watch the server logs for segfault messages
   - Check that workers don't restart unexpectedly
   - Verify memory usage stays reasonable

3. **Load testing:**
   - Make several requests to the application
   - Create background jobs to test Sidekiq stability
   - Monitor system resources

## Rollback Instructions

If these changes cause issues, you can:

1. **Remove the new files:**
   ```bash
   rm bin/check-ruby-version bin/setup-rbenv bin/safe-start
   rm config/initializers/memory_management.rb
   rm SEGFAULT_FIXES.md
   ```

2. **Revert configuration changes:**
   ```bash
   git checkout config/puma.rb config/initializers/sidekiq.rb
   ```

3. **Start normally:**
   ```bash
   bundle exec rails server
   ```

## Additional Resources

- [Ruby Memory Management](https://ruby-doc.org/core/GC.html)
- [Puma Configuration](https://github.com/puma/puma/blob/master/docs/deployment.md)
- [Fork Safety in Ruby](https://blog.phusion.nl/2017/10/13/why-ruby-app-servers-break-on-macos-high-sierra-and-what-can-be-done-about-it/)
- [Debugging Ruby Segfaults](https://blog.honeybadger.io/debugging-ruby-segfaults/)

## Support

If you continue to experience segfaults after applying these fixes:

1. Ensure you're using the correct Ruby version
2. Check that all environment variables are set correctly
3. Review crash reports for new patterns
4. Consider updating Ruby to the latest patch version
5. Test with minimal configuration (single worker, few threads)
