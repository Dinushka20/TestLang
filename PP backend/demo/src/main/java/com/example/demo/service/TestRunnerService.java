package com.example.demo.service;

import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.*;
import java.nio.file.*;
import java.util.concurrent.TimeUnit;

@Service
public class TestRunnerService {

    public String processTestFile(MultipartFile file) throws Exception {
        // Create temp dir
        Path tempDir = Files.createTempDirectory("testlang");
        Path testFile = tempDir.resolve("input.test");
        Files.copy(file.getInputStream(), testFile, StandardCopyOption.REPLACE_EXISTING);

        // Path to your testlang.exe parser
        File workingDir = new File("C:/Users/Dinushka Sandeepa/OneDrive/Desktop/PP backend/demo");

        // 1️⃣ Run parser -> generates GeneratedTests.java
        ProcessBuilder parser = new ProcessBuilder("./testlang.exe", testFile.toString());
        parser.directory(workingDir);
        parser.redirectErrorStream(true);
        Process p1 = parser.start();
        String parserOutput = new String(p1.getInputStream().readAllBytes());
        p1.waitFor(10, TimeUnit.SECONDS);

        Path genFile = workingDir.toPath().resolve("GeneratedTests.java");
        if (!Files.exists(genFile)) {
            throw new RuntimeException("GeneratedTests.java not found. Parser failed.\n" + parserOutput);
        }

        // 2️⃣ Compile GeneratedTests.java
        ProcessBuilder compile = new ProcessBuilder("javac", "GeneratedTests.java");
        compile.directory(workingDir);
        compile.redirectErrorStream(true);
        Process p2 = compile.start();
        String compileOut = new String(p2.getInputStream().readAllBytes());
        p2.waitFor(10, TimeUnit.SECONDS);

        // 3️⃣ Run tests via JUnit Console Launcher
        ProcessBuilder run = new ProcessBuilder(
                "java", "-jar", "junit-platform-console-standalone-1.10.2.jar",
                "--class-path", ".", "--scan-class-path");
        run.directory(workingDir);
        run.redirectErrorStream(true);
        Process p3 = run.start();
        String testOutput = new String(p3.getInputStream().readAllBytes());
        p3.waitFor(20, TimeUnit.SECONDS);

        return "=== Parser Output ===\n" + parserOutput +
                "\n=== Compilation Output ===\n" + compileOut +
                "\n=== Test Results ===\n" + testOutput;
    }
}
