package com.tvtime.backend;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.io.UncheckedIOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Deque;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * A tiny stand-in for api.themoviedb.org, built on the JDK's HTTP server. Tests point app.tmdb.base-url at it, so
 * they never need the network or a real token, and they can make "TMDB" fail on purpose (429, 500).
 * Routes are matched on path + decoded query (without api_key). Unknown routes answer 404, like TMDB does for unknown ids.
 * Like TMDB, it accepts either a v4 read access token (Bearer header) or a v3 API key (api_key query parameter).
 */
final class FakeTmdb {

	static final String TOKEN = "test.read-access.token";
	static final String API_KEY = "0123456789abcdef0123456789abcdef";

	record Reply(int status, String body, Map<String, String> headers) {
	}

	private final HttpServer server;
	private final Map<String, Deque<Reply>> routes = new ConcurrentHashMap<>();
	private final List<String> requests = new CopyOnWriteArrayList<>();

	private FakeTmdb(HttpServer server) {
		this.server = server;
	}

	static FakeTmdb start() {
		try {
			HttpServer server = HttpServer.create(new InetSocketAddress("localhost", 0), 0);
			FakeTmdb fake = new FakeTmdb(server);
			server.createContext("/", fake::handle);
			server.start();
			return fake;
		} catch (IOException e) {
			throw new UncheckedIOException(e);
		}
	}

	String baseUrl() {
		return "http://localhost:" + server.getAddress().getPort();
	}

	void reset() {
		routes.clear();
		requests.clear();
	}

	void json(String pathAndQuery, String body) {
		replies(pathAndQuery, new Reply(200, body, Map.of()));
	}

	/** Replies are used in order; the last one repeats. */
	void replies(String pathAndQuery, Reply... replies) {
		routes.put(pathAndQuery, new ArrayDeque<>(Arrays.asList(replies)));
	}

	long hits(String pathAndQuery) {
		return requests.stream().filter(pathAndQuery::equals).count();
	}

	private void handle(HttpExchange exchange) throws IOException {
		String query = exchange.getRequestURI().getQuery();
		boolean apiKeyValid = false;
		if (query != null) {
			List<String> params = new ArrayList<>(Arrays.asList(query.split("&")));
			apiKeyValid = params.remove("api_key=" + API_KEY);
			query = params.isEmpty() ? null : String.join("&", params);
		}
		boolean tokenValid = ("Bearer " + TOKEN).equals(exchange.getRequestHeaders().getFirst("Authorization"));
		String key = exchange.getRequestURI().getPath() + (query == null ? "" : "?" + query);
		requests.add(key);
		Reply reply;
		if (!tokenValid && !apiKeyValid) {
			reply = new Reply(401, "{\"status_message\":\"Invalid API key\"}", Map.of());
		} else {
			Deque<Reply> queue = routes.get(key);
			if (queue == null) {
				reply = new Reply(404, "{\"status_message\":\"The resource you requested could not be found.\"}", Map.of());
			} else {
				reply = queue.size() > 1 ? queue.poll() : queue.peek();
			}
		}
		byte[] body = reply.body().getBytes(StandardCharsets.UTF_8);
		exchange.getResponseHeaders().add("Content-Type", "application/json");
		reply.headers().forEach(exchange.getResponseHeaders()::add);
		exchange.sendResponseHeaders(reply.status(), body.length);
		try (OutputStream out = exchange.getResponseBody()) {
			out.write(body);
		}
	}

}
