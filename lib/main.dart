import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart' as stt;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
void main() {
  runApp(const HumanLikeAIApp());
}

class HumanLikeAIApp extends StatelessWidget {
  const HumanLikeAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HumanLikeChatScreen(),
    );
  }
}

class HumanLikeChatScreen extends StatefulWidget {
  const HumanLikeChatScreen({super.key});

  @override
  State<HumanLikeChatScreen> createState() => _HumanLikeChatScreenState();
}

class _HumanLikeChatScreenState extends State<HumanLikeChatScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening = false;
  bool _isBotSpeaking = false;
  String _lastWords = '';
  int _consecutiveWordsDetected = 0;
  bool _shouldListen = true;

  @override
  void initState() {
    super.initState();
    _initializeTTS();
  }

  void _initializeTTS() {
    _tts.setStartHandler(() {
      setState(() => _isBotSpeaking = true);
    });

    _tts.setCompletionHandler(() {
      setState(() => _isBotSpeaking = false);
      _startListening(); // Resume listening automatically
    });

    _tts.setCancelHandler(() {
      setState(() => _isBotSpeaking = false);
      _startListening(); // Resume listening immediately after interrupt
    });
  }

Future<void> _startListening() async {
  if (!_shouldListen) return;

  bool available = await _speech.initialize(
    onStatus: (status) async {
      if (status == 'notListening' && !_isBotSpeaking && _shouldListen) {
        await _startListening(); // Only restart if allowed
      }
    },
    onError: (error) {
      debugPrint('Speech error: $error');
    },
  );

  if (available && _shouldListen) {
    setState(() => _isListening = true);
    await _speech.listen(
      onResult: _onSpeechResult,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      cancelOnError: false,
    );
  }
}

Future<void> _stopListening() async {
  _shouldListen = false; // Stop auto-restart
  await _speech.stop();
  setState(() => _isListening = false);
}

  Future<void> _onSpeechResult(stt.SpeechRecognitionResult result) async {
    _lastWords = result.recognizedWords;

    // Check if user speaks while bot is speaking (interrupt)
    if (_isBotSpeaking && _lastWords.isNotEmpty) {
      _consecutiveWordsDetected++;

      if (_consecutiveWordsDetected >= 2 ||
          _lastWords.split(' ').length >= 3) {
        await _tts.stop(); // interrupt the bot
        _consecutiveWordsDetected = 0;
        _respondToUser(_lastWords); // process user query immediately
      }
    } else if (!_isBotSpeaking && result.finalResult) {
      _respondToUser(_lastWords);
    }
  }

  Future<void> _respondToUser(String userSpeech) async {
    if (userSpeech.isEmpty) return;

    setState(() => _isListening = false);
    await _speech.stop();

    // Simple mock AI response
    String botResponse = _generateBotReply(userSpeech);

    // Speak response
    await _tts.speak(botResponse);
  }

  String _generateBotReply(String userText) {
    userText = userText.toLowerCase();

    if (userText.contains("hello")) {
      return "Hi there! How are you today?";
    } else if (userText.contains("how are you")) {
      return "I’m great! Just excited to chat with you.";
    } else if (userText.contains("name")) {
      return "I’m your AI assistant built in Flutter.";
    } else if (userText.contains("bye")) {
      return "Goodbye! Talk to you soon.";
    } else {
      return "Interesting! Tell me more about that.";
    }
  }

  Future<void> _startConversation() async {
    _shouldListen = true;
    await _startListening();
  }

Future<void> _stopConversation() async {
  _shouldListen = false;
  await _tts.stop();
  await _stopListening();
  setState(() {
    _isListening = false;
    _isBotSpeaking = false;
  });
}

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Human-like Conversational AI'),
        backgroundColor: Colors.deepPurpleAccent,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _isListening
                    ? "Listening..."
                    : _isBotSpeaking
                        ? "Speaking..."
                        : "Idle",
                style: TextStyle(
                  color: _isListening
                      ? Colors.greenAccent
                      : _isBotSpeaking
                          ? Colors.orangeAccent
                          : Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _isListening || _isBotSpeaking
                    ? _stopConversation
                    : _startConversation,
                icon: Icon(
                  _isListening || _isBotSpeaking
                      ? Icons.stop_circle_outlined
                      : Icons.mic,
                  size: 28,
                ),
                label: Text(
                  _isListening || _isBotSpeaking ? "Stop" : "Start",
                  style: const TextStyle(fontSize: 20),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurpleAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 50),
              Text(
                "Last Heard: $_lastWords",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
