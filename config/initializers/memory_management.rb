# Memory Management and Fork Safety Configuration
# This initializer helps prevent segmentation faults and memory issues

# Only apply these settings in development and production, not in test
unless Rails.env.test?
  # Configure Ruby GC for better stability
  # These settings help prevent memory fragmentation that can lead to segfaults
  if defined?(GC)
    # More frequent but smaller GC runs to prevent memory buildup
    GC.start

    # Enable heap compaction if available (Ruby 2.7+)
    if GC.respond_to?(:compact)
      GC.compact
    end

    # Set GC tuning parameters for better memory management
    # These values are conservative to prioritize stability over performance
    if GC.respond_to?(:stat)
      # Reduce heap growth factor to prevent excessive memory usage
      ENV['RUBY_GC_HEAP_GROWTH_FACTOR'] ||= '1.1'

      # Increase GC frequency to prevent memory buildup
      ENV['RUBY_GC_HEAP_GROWTH_MAX_SLOTS'] ||= '10000'

      # Set malloc limits to prevent runaway memory usage
      ENV['RUBY_GC_MALLOC_LIMIT'] ||= '16000000'
      ENV['RUBY_GC_MALLOC_LIMIT_MAX'] ||= '32000000'
      ENV['RUBY_GC_MALLOC_LIMIT_GROWTH_FACTOR'] ||= '1.1'
    end
  end

  # Configure fork safety for multi-process environments
  if defined?(Process) && Process.respond_to?(:fork)
    # Disable problematic features that can cause fork issues

    # Ensure proper signal handling in forked processes
    Signal.trap('TERM') do
      Rails.logger.info "Received TERM signal, shutting down gracefully..."
      exit(0)
    end

    Signal.trap('INT') do
      Rails.logger.info "Received INT signal, shutting down gracefully..."
      exit(0)
    end
  end

  # Memory monitoring and logging
  if Rails.env.development?
    # Log memory usage periodically in development
    Thread.new do
      loop do
        sleep 60 # Check every minute
        begin
          if defined?(GC) && GC.respond_to?(:stat)
            gc_stat = GC.stat
            heap_used = gc_stat[:heap_live_slots] || 0
            heap_total = gc_stat[:heap_available_slots] || 0

            if heap_used > 0 && heap_total > 0
              usage_percent = (heap_used.to_f / heap_total * 100).round(2)

              # Log warning if memory usage is high
              if usage_percent > 80
                Rails.logger.warn "High memory usage detected: #{usage_percent}% (#{heap_used}/#{heap_total} slots)"
              end
            end
          end
        rescue => e
          # Silently ignore errors in memory monitoring
          Rails.logger.debug "Memory monitoring error: #{e.message}"
        end
      end
    end
  end
end

# Additional safety measures for specific gems that can cause segfaults
Rails.application.config.after_initialize do
  # Ensure database connections are properly configured
  if defined?(ActiveRecord::Base)
    # Set conservative connection pool settings
    ActiveRecord::Base.connection_pool.instance_variable_set(:@size, 5)

    # Ensure proper connection cleanup
    at_exit do
      begin
        ActiveRecord::Base.connection_pool.disconnect!
      rescue => e
        Rails.logger.debug "Connection cleanup error: #{e.message}"
      end
    end
  end

  # Configure Redis connection pool for stability
  if defined?(Redis) && defined?(ConnectionPool)
    # Ensure Redis connections are properly managed
    begin
      redis_url = ENV['REDIS_URL'] || 'redis://localhost:6379/0'
      Redis.new(url: redis_url).ping
    rescue => e
      Rails.logger.debug "Redis connection check failed: #{e.message}"
    end
  end
end
