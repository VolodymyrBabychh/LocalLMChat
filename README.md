# LocalLMChat

`LocalLMChat` is a Tuist-managed macOS SwiftUI chat app built from the requirements in `MacPaw_Test_Task_Senior_Research_Engineer.pdf`.

The architecture is split across a thin app target and focused Swift packages:

- `LocalLMChat` app target handles window state, actions, and orchestration.
- `LocalLLMKit` handles local model loading, prompt preparation, response generation, and streaming.
- `LocalLLMModelDownloader` handles model catalog, local storage, download/resume, and deletion.
- `LocalLMChatUI` holds the design system, reusable views, and snapshot tests.

## What is implemented

- macOS chat UI in SwiftUI with a separate UI package
- Local MLX model loading and streaming
- Downloadable default model plus model picker support
- Local model storage in `~/Documents/LocalLMChat/Models`
- Snapshot tests for UI package
- Integration tests against a real local model

## Setup

```bash
make setup
```

This command:
- ensures `tuist` is installed and up to date enough for the project
- ensures `hf` is available
- generates the Tuist project
- downloads the default lightweight MLX model

Open `LocalLMChat.xcworkspace` after setup, or launch the app with:

```bash
make run
```

## Tests

```bash
make test
```

This runs the full suite:
- package tests
- UI snapshot tests
- integration tests against the default local model

