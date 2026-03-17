import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const RunnerGame());
}

class RunnerGame extends StatelessWidget {
  const RunnerGame({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GamePage(),
    );
  }
}

class Obstacle {
  double x; // 0.0 to 1.0 (fraction of screen width)
  double y; // 0.0 to 1.0 (fraction of screen height)

  Obstacle(this.x, this.y);
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  final FocusNode focusNode = FocusNode();

  // Player position as fraction of screen (0.0 to 1.0)
  double playerX = 0.5;
  double playerY = 0.85;

  bool gameStarted = false;
  bool gameOver = false;
  int score = 0;

  List<Obstacle> obstacles = [];
  Timer? gameTimer;
  final Random random = Random();

  // Movement flags
  bool movingLeft = false;
  bool movingRight = false;
  bool movingUp = false;
  bool movingDown = false;

  // Sizes as fraction of screen
  static const double playerSize = 0.08;
  static const double obstacleSize = 0.07;
  static const double moveSpeed = 0.018;
  double obstacleSpeed = 0.012; // mutable so it can increase over time
  static const int minObstacles = 8;

  Timer? speedTimer;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () => focusNode.requestFocus());
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    speedTimer?.cancel();
    focusNode.dispose();
    super.dispose();
  }

  void startGame() {
    setState(() {
      gameStarted = true;
      gameOver = false;
      score = 0;
      playerX = 0.5;
      playerY = 0.85;
      obstacles.clear();
      obstacleSpeed = 0.012; // reset speed on new game
    });

    for (int i = 0; i < minObstacles; i++) {
      obstacles.add(Obstacle(_randomX(), -0.1 - (i * 0.15)));
    }

    // Increase speed every 10 seconds, capped at 0.04
    speedTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!gameOver) {
        setState(() {
          obstacleSpeed = (obstacleSpeed + 0.004).clamp(0.012, 0.04);
        });
      }
    });

    gameTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      setState(() {
        _updatePlayer();
        _updateObstacles();
        _checkCollisions();
        if (!gameOver) score++;
      });
    });
  }

  double _randomX() => 0.05 + random.nextDouble() * 0.90;

  void _updatePlayer() {
    if (movingLeft) playerX = (playerX - moveSpeed).clamp(0.02, 0.98);
    if (movingRight) playerX = (playerX + moveSpeed).clamp(0.02, 0.98);
    if (movingUp) playerY = (playerY - moveSpeed).clamp(0.05, 0.95);
    if (movingDown) playerY = (playerY + moveSpeed).clamp(0.05, 0.95);
  }

  void _updateObstacles() {
    for (var o in obstacles) {
      o.y += obstacleSpeed;
    }

    obstacles.removeWhere((o) => o.y > 1.1);

    while (obstacles.length < minObstacles) {
      double topY = obstacles.isEmpty
          ? -0.1
          : obstacles.map((o) => o.y).reduce(min) - 0.12;
      obstacles.add(Obstacle(_randomX(), topY - random.nextDouble() * 0.15));
    }
  }

  void _checkCollisions() {
    if (gameOver) return;
    for (var o in obstacles) {
      double dx = (playerX - o.x).abs();
      double dy = (playerY - o.y).abs();
      double hitThreshold = (playerSize + obstacleSize) * 0.5;
      if (dx < hitThreshold && dy < hitThreshold) {
        _endGame();
        return;
      }
    }
  }

  void _endGame() {
    gameTimer?.cancel();
    speedTimer?.cancel();
    setState(() => gameOver = true);
  }

  void restartGame() {
    gameTimer?.cancel();
    speedTimer?.cancel();
    movingLeft = movingRight = movingUp = movingDown = false;
    setState(() {
      gameStarted = false;
      gameOver = false;
      score = 0;
      playerX = 0.5;
      playerY = 0.85;
      obstacles.clear();
    });
    focusNode.requestFocus();
  }

  void handleKey(KeyEvent event) {
    if (gameOver || !gameStarted) return;
    final pressed = event is KeyDownEvent || event is KeyRepeatEvent;
    final released = event is KeyUpEvent;

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (pressed) movingLeft = true;
      if (released) movingLeft = false;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (pressed) movingRight = true;
      if (released) movingRight = false;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (pressed) movingUp = true;
      if (released) movingUp = false;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (pressed) movingDown = true;
      if (released) movingDown = false;
    }
  }

  Widget _directionButton({
    required IconData icon,
    required VoidCallback onStart,
    required VoidCallback onStop,
  }) {
    return GestureDetector(
      onTapDown: (_) => onStart(),
      onTapUp: (_) => onStop(),
      onTapCancel: onStop,
      onPanStart: (_) => onStart(),
      onPanEnd: (_) => onStop(),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: focusNode,
      onKeyEvent: handleKey,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final W = constraints.maxWidth;
            final H = constraints.maxHeight;

            return Container(
              width: W,
              height: H,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0a0a1a), Color(0xFF1a0a3a)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Stack(
                children: [
                  // Subtle vertical guide lines
                  ...List.generate(4, (i) {
                    return Positioned(
                      left: W * (i + 1) / 5,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 1,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    );
                  }),

                  // OBSTACLES
                  ...obstacles.map((o) {
                    return Positioned(
                      left: o.x * W - (obstacleSize * W) / 2,
                      top: o.y * H - (obstacleSize * H) / 2,
                      child: Container(
                        width: obstacleSize * W,
                        height: obstacleSize * H,
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  }),

                  // PLAYER
                  Positioned(
                    left: playerX * W - (playerSize * W) / 2,
                    top: playerY * H - (playerSize * H) / 2,
                    child: Icon(
                      Icons.directions_run,
                      size: playerSize * W,
                      color: Colors.white,
                    ),
                  ),

                  // SCORE
                  Positioned(
                    top: 50,
                    left: 20,
                    child: Text(
                      "Score: $score",
                      style: const TextStyle(
                        fontSize: 26,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // START SCREEN
                  if (!gameStarted && !gameOver)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            "DODGE!",
                            style: TextStyle(
                              fontSize: 52,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 6,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "Move anywhere on screen\nto dodge the falling blocks",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white60,
                            ),
                          ),
                          const SizedBox(height: 32),
                          ElevatedButton(
                            onPressed: startGame,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 40,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text(
                              "START GAME",
                              style: TextStyle(
                                fontSize: 22,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // GAME OVER
                  if (gameOver)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 32,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              "GAME OVER",
                              style: TextStyle(
                                fontSize: 42,
                                color: Colors.redAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "Score: $score",
                              style: const TextStyle(
                                fontSize: 28,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: restartGame,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              child: const Text(
                                "Play Again",
                                style: TextStyle(
                                  fontSize: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // D-PAD CONTROLS
                  if (gameStarted && !gameOver)
                    Positioned(
                      bottom: 30,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          _directionButton(
                            icon: Icons.arrow_upward,
                            onStart: () => setState(() => movingUp = true),
                            onStop: () => setState(() => movingUp = false),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _directionButton(
                                icon: Icons.arrow_back,
                                onStart: () =>
                                    setState(() => movingLeft = true),
                                onStop: () =>
                                    setState(() => movingLeft = false),
                              ),
                              const SizedBox(width: 56),
                              _directionButton(
                                icon: Icons.arrow_forward,
                                onStart: () =>
                                    setState(() => movingRight = true),
                                onStop: () =>
                                    setState(() => movingRight = false),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _directionButton(
                            icon: Icons.arrow_downward,
                            onStart: () => setState(() => movingDown = true),
                            onStop: () => setState(() => movingDown = false),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
