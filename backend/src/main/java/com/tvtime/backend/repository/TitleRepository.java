package com.tvtime.backend.repository;

import com.tvtime.backend.domain.Title;
import com.tvtime.backend.domain.TitleKind;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

/** Spring Data generates the implementation at startup from the method name. Catalog search is in CatalogQueryRepository. */
public interface TitleRepository extends JpaRepository<Title, Long> {

	Optional<Title> findByKindAndExternalId(TitleKind kind, String externalId);

	List<Title> findByExternalIdIn(Collection<String> externalIds);

	boolean existsByLastSyncedAtIsNotNull();

}
