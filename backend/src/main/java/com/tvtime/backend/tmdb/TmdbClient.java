package com.tvtime.backend.tmdb;

import com.tvtime.backend.config.TmdbProperties;
import com.tvtime.backend.domain.TitleKind;
import com.tvtime.backend.exception.TmdbNotConfiguredException;
import com.tvtime.backend.exception.TmdbNotFoundException;
import com.tvtime.backend.exception.TmdbRateLimitedException;
import com.tvtime.backend.exception.TmdbUnavailableException;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpRequest;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.http.client.support.HttpRequestWrapper;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.util.UriComponentsBuilder;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

import java.net.URI;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

/**
 * The only class that talks HTTP to TMDB (https://developer.themoviedb.org/reference).
 * Every failure becomes one of our exceptions, so callers never see RestClient or HTTP details.
 * Lookups are cached (@Cacheable): repeated searches and re-imports within minutes do not hit TMDB again.
 */
@Component
public class TmdbClient {

	/** TMDB's append_to_response accepts at most 20 extra objects per request. */
	static final int SEASONS_PER_REQUEST = 20;

	private static final Duration DEFAULT_RETRY_WAIT = Duration.ofSeconds(1);
	private static final Duration MAX_RETRY_WAIT = Duration.ofSeconds(5);
	private static final JsonMapper JSON = JsonMapper.builder().build();

	private final TmdbProperties properties;
	private final RestClient http;

	public TmdbClient(TmdbProperties properties) {
		this.properties = properties;
		// Without timeouts, a hung TMDB would hold our request threads forever.
		SimpleClientHttpRequestFactory requests = new SimpleClientHttpRequestFactory();
		requests.setConnectTimeout(properties.connectTimeout());
		requests.setReadTimeout(properties.readTimeout());
		RestClient.Builder builder = RestClient.builder()
				.baseUrl(properties.baseUrl())
				.requestFactory(requests)
				.defaultHeader(HttpHeaders.ACCEPT, MediaType.APPLICATION_JSON_VALUE);
		String credential = properties.apiToken();
		if (properties.usesReadAccessToken()) {
			builder.defaultHeader(HttpHeaders.AUTHORIZATION, "Bearer " + credential);
		} else if (properties.isConfigured()) {
			// A v3 API key travels as ?api_key=..., added to every request by an interceptor.
			builder.requestInterceptor((request, body, execution) -> execution.execute(withApiKey(request, credential), body));
		}
		this.http = builder.build();
	}

	public boolean isConfigured() {
		return properties.isConfigured();
	}

	@Cacheable(cacheNames = "tmdb-search", key = "#query.toLowerCase() + ':' + #page")
	public TmdbModels.Page search(String query, int page) {
		return get(TmdbModels.Page.class, "/search/multi?query={query}&page={page}&include_adult=false", query, page);
	}

	public TmdbModels.Page popular(TitleKind kind, int page) {
		String path = kind == TitleKind.MOVIE ? "/movie/popular?page={page}" : "/tv/popular?page={page}";
		return get(TmdbModels.Page.class, path, page);
	}

	@Cacheable("tmdb-movie")
	public TmdbModels.Movie movie(long id) {
		return get(TmdbModels.Movie.class, "/movie/{id}", id);
	}

	@Cacheable("tmdb-show")
	public TmdbModels.Show show(long id) {
		return get(TmdbModels.Show.class, "/tv/{id}", id);
	}

	/**
	 * Episodes of the given seasons. Instead of one request per season, append_to_response asks for up to 20 seasons
	 * in one request ("season/1,season/2,..."), so a 13-season show costs one request here, not 13.
	 */
	@Cacheable(cacheNames = "tmdb-seasons", key = "#showId + ':' + #seasonNumbers")
	public List<TmdbModels.Season> seasons(long showId, List<Integer> seasonNumbers) {
		List<TmdbModels.Season> seasons = new ArrayList<>();
		for (int from = 0; from < seasonNumbers.size(); from += SEASONS_PER_REQUEST) {
			List<Integer> batch = seasonNumbers.subList(from, Math.min(from + SEASONS_PER_REQUEST, seasonNumbers.size()));
			String append = batch.stream().map(n -> "season/" + n).collect(Collectors.joining(","));
			// The response is the show object plus one key per season ("season/1": {...}), so it is read as a tree.
			JsonNode response = get(JsonNode.class, "/tv/{id}?append_to_response={append}", showId, append);
			for (int number : batch) {
				JsonNode season = response.get("season/" + number);
				if (season != null && season.isObject()) {
					seasons.add(JSON.treeToValue(season, TmdbModels.Season.class));
				}
			}
		}
		return seasons;
	}

	private <T> T get(Class<T> type, String uri, Object... variables) {
		if (!properties.isConfigured()) {
			throw new TmdbNotConfiguredException();
		}
		try {
			return send(type, uri, variables);
		} catch (TmdbRateLimitedException e) {
			// TMDB told us how long to wait. Wait once (capped) and retry; a second 429 reaches the caller as a 503.
			sleep(e.getRetryAfter());
			return send(type, uri, variables);
		}
	}

	private <T> T send(Class<T> type, String uri, Object... variables) {
		try {
			return http.get().uri(uri, variables).retrieve()
					.onStatus(HttpStatusCode::isError, (request, response) -> {
						int status = response.getStatusCode().value();
						switch (status) {
							case 429 -> throw new TmdbRateLimitedException(retryAfter(response.getHeaders()));
							case 404 -> throw new TmdbNotFoundException();
							case 401 -> throw new TmdbUnavailableException("TMDB rejected the API token");
							default -> throw new TmdbUnavailableException("TMDB answered HTTP " + status);
						}
					})
					.body(type);
		} catch (ResourceAccessException e) {
			// Connection refused, DNS failure or timeout.
			throw new TmdbUnavailableException("TMDB could not be reached");
		}
	}

	private static HttpRequest withApiKey(HttpRequest request, String apiKey) {
		return new HttpRequestWrapper(request) {
			@Override
			public URI getURI() {
				return UriComponentsBuilder.fromUri(super.getURI()).queryParam("api_key", apiKey).build(true).toUri();
			}
		};
	}

	private static Duration retryAfter(HttpHeaders headers) {
		try {
			Duration wait = Duration.ofSeconds(Long.parseLong(headers.getFirst(HttpHeaders.RETRY_AFTER)));
			return wait.compareTo(MAX_RETRY_WAIT) > 0 ? MAX_RETRY_WAIT : wait;
		} catch (NumberFormatException e) {
			return DEFAULT_RETRY_WAIT;
		}
	}

	private static void sleep(Duration duration) {
		try {
			Thread.sleep(duration);
		} catch (InterruptedException e) {
			Thread.currentThread().interrupt();
			throw new TmdbUnavailableException("Interrupted while waiting for TMDB");
		}
	}

}
