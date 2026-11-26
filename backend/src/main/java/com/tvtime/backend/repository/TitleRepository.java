package com.tvtime.backend.repository;

import com.tvtime.backend.domain.Title;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

/** Spring Data generates the implementation at startup from the method name. */
public interface TitleRepository extends JpaRepository<Title, Long> {

	List<Title> findAllByOrderByNameAsc();

}
