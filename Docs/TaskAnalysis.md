# PDF Analysis

Source: `MacPaw_Test_Task_Senior_Research_Engineer.pdf`

## Extracted requirements

- Build a simple macOS chat app with a minimal working flow.
- Split the codebase into two parts:
  - a main app for input and output
  - a separate Swift Package for model loading, prompt preparation, and generation
- Use a local LLM through Apple's MLX stack.
- Streaming output is optional.
- Include build and run instructions in a README.

## Implementation choices

- `LocalLMChat` is a lightweight SwiftUI macOS app generated through Tuist manifests.
- `LocalLLMKit` is a separate Swift package that owns:
  - model-directory validation
  - prompt preparation
  - MLX model loading
  - reusable response and response-stream APIs
- The app stays UI-focused and only coordinates user actions, transcript state, and status messages.
- The optional streaming requirement is implemented through `AsyncThrowingStream`.

## Assumptions

- The local model already exists on disk in MLX format.
- The project targets Apple silicon on macOS 14 or later, matching MLX's supported environment.
- The task brief did not require downloader integration, so the initial version is intentionally local-only.
