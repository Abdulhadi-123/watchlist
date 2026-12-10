package com.tvtime.backend.dto;

import com.tvtime.backend.domain.WatchStatus;
import jakarta.validation.constraints.NotNull;

public record StatusRequest(@NotNull WatchStatus status) {
}
