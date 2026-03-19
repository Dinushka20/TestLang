package com.example.demo.controller;

import com.example.demo.service.TestRunnerService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/tests")
@CrossOrigin(origins = "*") // optional: allow requests from frontend
public class TestController {

    @Autowired
    private TestRunnerService testRunnerService;

    @PostMapping("/run")
    public ResponseEntity<?> runTestFile(@RequestParam("file") MultipartFile file) {
        try {
            String result = testRunnerService.processTestFile(file);
            return ResponseEntity.ok(result);
        } catch (Exception e) {
            return ResponseEntity.internalServerError().body("Error: " + e.getMessage());
        }
    }
}
