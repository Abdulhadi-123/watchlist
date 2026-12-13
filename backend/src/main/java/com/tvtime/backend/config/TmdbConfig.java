package com.tvtime.backend.config;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Turns on the Spring features M6 uses: @Cacheable (TMDB responses, Caffeine-backed), @Scheduled (daily popular
 * import) and @Async (the first import at startup runs in the background so startup is not delayed).
 */
@Configuration
@EnableCaching
@EnableScheduling
@EnableAsync
@EnableConfigurationProperties(TmdbProperties.class)
public class TmdbConfig {
}
