package com.videoplatform.auth.repository;

import com.videoplatform.auth.model.User;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface UserRepository extends JpaRepository<User, Long> {

    // Finds a user so we can check their password during login
    Optional<User> findByEmail(String email);

    // Used during Registration to prevent duplicates
    boolean existsByEmail(String email);

    // Used during Registration to ensure unique handles
    boolean existsByUsername(String username);
}