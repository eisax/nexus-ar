# Voice Navigation Feature

This implementation adds voice navigation capabilities to the Three.js Flutter WebView app using speech recognition, HTTP API calls, and text-to-speech.

## Features

- **Voice Recognition**: Listen to user voice commands using the device microphone
- **HTTP API Integration**: Send recognized text to backend services for processing
- **Text-to-Speech**: Speak responses back to the user
- **Visual Feedback**: Real-time status indicators showing listening, processing, and response states
- **Voice Commands**: Support for various navigation-related voice commands

## How to Use

1. **Start Voice Navigation**: Tap the filter button (microphone icon) in the navigation view
2. **Speak Commands**: The app will listen for your voice commands
3. **Get Responses**: The app will process your command and speak back the response
4. **Stop**: Say "stop", "exit", or "quit" to stop voice navigation

## Supported Voice Commands

- **"Hello" / "Hi"**: Get a greeting and navigation help
- **"Where am I" / "Location"**: Get information about current location
- **"Route" / "Directions"**: Get navigation assistance
- **"Filter" / "Search"**: Get help with filtering and searching
- **"Help" / "What can you do"**: Get a list of available features
- **"Stop" / "Exit" / "Quit"**: Stop voice navigation

## Implementation Details

### Services

- **TTSService**: Handles text-to-speech functionality
- **SpeechService**: Manages speech recognition
- **HttpService**: Handles HTTP API calls for text processing

### Controllers

- **VoiceNavigationController**: Main controller that orchestrates voice navigation

### UI Components

- **Filter Button**: Toggle voice navigation on/off
- **Status Overlay**: Shows current state (listening, processing, response)
- **Visual Indicators**: Button color and icon changes based on state

## API Integration

The `HttpService` includes methods for:
- `sendTextForProcessing()`: Send text to backend API
- `getTextResponse()`: Retrieve processed responses
- `processTextWithMockResponse()`: Mock implementation for testing

## Setup

1. Ensure all dependencies are installed:
   ```bash
   flutter pub get
   ```

2. The services are automatically initialized in `main.dart`

3. For production use, update the API endpoint in `HttpService.baseUrl`

## Permissions

The app requires the following permissions:
- **Microphone**: For speech recognition
- **Camera**: For AR navigation features
- **Location**: For GPS-based navigation

## Testing

The implementation includes a mock API response system for testing. Replace the mock methods with actual API calls for production use.

## Error Handling

The implementation includes comprehensive error handling for:
- Network connectivity issues
- Speech recognition errors
- TTS errors
- Permission denials

## Future Enhancements

- Integration with actual navigation APIs
- Support for multiple languages
- Voice command customization
- Offline voice processing
- Advanced AR voice commands 