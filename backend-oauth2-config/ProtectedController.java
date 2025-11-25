package com.example.backend.controller;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
public class ProtectedController {

    @GetMapping("/public")
    public String publicEndpoint() {
        return "Este endpoint e publico";
    }

    @GetMapping("/protected")
    @PreAuthorize("hasAuthority('SCOPE_read')")
    public String protectedEndpoint() {
        return "Este endpoint requer autenticacao OAuth2";
    }

    @GetMapping("/admin")
    @PreAuthorize("hasRole('ADMIN')")
    public String adminEndpoint() {
        return "Este endpoint requer role ADMIN";
    }
}
