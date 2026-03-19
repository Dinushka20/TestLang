package com.example.demo.model;

public class User {
    private int id;
    private String username;
    private String role;

    // No-arg constructor is required for Jackson to deserialize
    public User() {
    }

    public User(int id, String username, String role) {
        this.id = id;
        this.username = username;
        this.role = role;
    }

    public int getId() {
        return id;
    }

    public void setId(int id) {  // Setter needed for Jackson
        this.id = id;
    }

    public String getUsername() {
        return username;
    }

    public void setUsername(String username) {  // Setter needed for Jackson
        this.username = username;
    }

    public String getRole() {
        return role;
    }

    public void setRole(String role) {  // Setter needed for Jackson
        this.role = role;
    }
}
