<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <title>Mr Chan's Year 7 Kitchen Lab | Multi-Recipe Cooking Game</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@400;500;600;700&family=Nunito:wght@600;700;800&display=swap" rel="stylesheet">
  <style>
    /* Custom Game Fonts & Animations */
    body {
      font-family: 'Nunito', sans-serif;
      background: radial-gradient(circle at top, #fef3c7 0%, #fde68a 50%, #fcd34d 100%);
      user-select: none;
      -webkit-user-select: none;
      overflow-x: hidden;
    }

    h1, h2, h3, .game-font {
      font-family: 'Fredoka', sans-serif;
    }

    /* 3D Bubble Button Effect */
    .btn-bubble {
      transition: all 0.15s cubic-bezier(0.34, 1.56, 0.64, 1);
      box-shadow: 0 5px 0 rgba(0, 0, 0, 0.2), 0 8px 15px rgba(0, 0, 0, 0.12);
    }
    .btn-bubble:hover:not(:disabled) {
      transform: translateY(-2px);
      box-shadow: 0 7px 0 rgba(0, 0, 0, 0.2), 0 10px 20px rgba(0, 0, 0, 0.15);
    }
    .btn-bubble:active:not(:disabled) {
      transform: translateY(3px);
      box-shadow: 0 2px 0 rgba(0, 0, 0, 0.2), 0 4px 8px rgba(0, 0, 0, 0.1);
    }
    .btn-bubble:disabled {
      opacity: 0.45;
      cursor: not-allowed;
      transform: none;
    }

    /* Dish Card Selection Styling */
    .dish-card {
      transition: all 0.2s cubic-bezier(0.34, 1.56, 0.64, 1);
    }
    .dish-card:hover {
      transform: translateY(-4px);
    }
    .dish-card.selected {
      border-color: #ea580c;
      background-color: #fff7ed;
      box-shadow: 0 0 0 4px rgba(234, 88, 12, 0.25), 0 10px 20px rgba(0, 0, 0, 0.1);
    }

    /* Wok & Pan Animations */
    @keyframes wokShake {
      0%, 100% { transform: rotate(0deg) translateX(0); }
      25% { transform: rotate(-3deg) translateX(-5px); }
      50% { transform: rotate(3deg) translateX(5px); }
      75% { transform: rotate(-1.5deg) translateX(-2px); }
    }
    .animate-wok-stir {
      animation: wokShake 0.35s ease-in-out;
    }

    @keyframes floatUp {
      0% { opacity: 1; transform: translateY(0) scale(1); }
      100% { opacity: 0; transform: translateY(-45px) scale(1.25); }
    }
    .floating-feedback {
      animation: floatUp 0.95s ease-out forwards;
      pointer-events: none;
    }

    @keyframes pulseGlow {
      0%, 100% { box-shadow: 0 0 0 0 rgba(245, 158, 11, 0.55); }
      50% { box-shadow: 0 0 0 10px rgba(245, 158, 11, 0); }
    }
    .pulse-ring {
      animation: pulseGlow 1.8s infinite;
    }

    /* Print optimization for Certificate */
    @media print {
      body { background: white !important; }
      header, footer, #no-print-controls { display: none !important; }
      #game-container { border: none !important; box-shadow: none !important; }
    }
  </style>
</head>
<body class="min-h-screen flex flex-col justify-between text-slate-800">

  <!-- TOP HUD BAR -->
  <header class="bg-gradient-to-r from-amber-600 via-orange-500 to-amber-600 text-white shadow-lg sticky top-0 z-30 border-b-4 border-amber-800">
    <div class="max-w-5xl mx-auto px-3 py-2.5 flex flex-wrap items-center justify-between gap-2">
      <div class="flex items-center gap-2.5">
        <button onclick="returnToMenu()" title="Back to Dish Menu" class="bg-white/20 hover:bg-white/30 p-2 rounded-2xl text-2xl shadow-inner transition cursor-pointer">
          👨‍🍳
        </button>
        <div>
          <h1 class="text-base sm:text-xl font-bold tracking-wide leading-tight">Mr Chan's Year 7 Kitchen Lab</h1>
          <p id="hud-dish-subtitle" class="text-xs text-amber-100 font-semibold">Sha Tin, Hong Kong • Multi-Recipe Practical</p>
        </div>
      </div>

      <!-- Sound Toggle, Master Badges, Safety & Score HUD -->
      <div class="flex items-center gap-1.5 sm:gap-2.5">
        <button id="btn-sound" onclick="toggleSound()" class="bg-amber-900/60 hover:bg-amber-900/80 border-2 border-amber-300 px-2.5 py-1.5 rounded-xl text-sm font-bold shadow cursor-pointer" title="Toggle Sound Effects">
          🔊
        </button>

        <div class="bg-purple-800/80 border-2 border-purple-300 px-2.5 py-1 rounded-xl flex items-center gap-1 shadow" title="Dishes Completed">
          <span class="text-sm">🏆</span>
          <div class="leading-none">
            <span class="text-[9px] uppercase tracking-wider text-purple-200 block">Dishes</span>
            <span id="hud-dishes" class="font-bold text-xs sm:text-sm">0/4</span>
          </div>
        </div>

        <div class="bg-emerald-700/85 border-2 border-emerald-300 px-2.5 py-1 rounded-xl flex items-center gap-1 shadow">
          <span class="text-sm">🧼</span>
          <div class="leading-none">
            <span class="text-[9px] uppercase tracking-wider text-emerald-200 block">Safety</span>
            <span id="hud-safety" class="font-bold text-xs sm:text-sm">0/3</span>
          </div>
        </div>

        <div class="bg-amber-900/80 border-2 border-amber-300 px-3 py-1 rounded-xl flex items-center gap-1 shadow">
          <span class="text-sm">⭐</span>
          <div class="leading-none">
            <span class="text-[9px] uppercase tracking-wider text-amber-200 block">Score</span>
            <span id="hud-score" class="font-bold text-sm sm:text-base">0</span>
          </div>
        </div>
      </div>
    </div>

    <!-- Step Progress Indicator -->
    <div id="step-nav" class="bg-amber-950/35 px-3 py-1.5 hidden">
      <div class="max-w-5xl mx-auto grid grid-cols-4 gap-1.5 text-center text-xs sm:text-sm font-bold">
        <div id="nav-1" class="py-1 px-2 rounded-lg bg-white text-amber-700 shadow">1. Prep & Safety</div>
        <div id="nav-2" class="py-1 px-2 rounded-lg bg-amber-900/40 text-amber-100">2. Primary Cook</div>
        <div id="nav-3" class="py-1 px-2 rounded-lg bg-amber-900/40 text-amber-100">3. Wok / Pan Skill</div>
        <div id="nav-4" class="py-1 px-2 rounded-lg bg-amber-900/40 text-amber-100">4. Finish & Plate</div>
      </div>
    </div>
  </header>

  <!-- MAIN GAME STAGE -->
  <main class="flex-grow flex items-center justify-center p-3 sm:p-5">
    <div id="game-container" class="w-full max-w-4xl bg-white/95 backdrop-blur rounded-3xl shadow-2xl border-4 border-amber-400 overflow-hidden relative">

      <!-- ==================== SCREEN 0: DISH SELECTION MENU ==================== -->
      <section id="screen-intro" class="p-5 sm:p-8 space-y-5">
        <div class="text-center space-y-2">
          <div class="inline-flex items-center gap-2 bg-amber-100 text-amber-900 border-2 border-amber-300 px-4 py-1 rounded-full text-xs sm:text-sm font-bold uppercase tracking-wider">
            <span>🇭🇰 Sha Tin Food Tech Lab</span>
            <span>•</span>
            <span id="master-badge-banner">Complete All 4 Dishes for Master Chef!</span>
          </div>
          <h2 class="text-2xl sm:text-4xl font-bold text-amber-700">Choose Your Practical Dish!</h2>
          <p class="text-slate-600 text-sm sm:text-base max-w-2xl mx-auto">
            Enter your name, pick one of Mr Chan's 4 Year 7 recipes below, and master kitchen safety, heat control, and plating!
          </p>
        </div>

        <!-- Student Name Input -->
        <div class="max-w-md mx-auto bg-amber-50 p-3.5 rounded-2xl border-2 border-amber-200 flex flex-col sm:flex-row items-center gap-2">
          <label for="student-name" class="text-xs sm:text-sm font-bold text-amber-900 shrink-0">Student Name:</label>
          <input id="student-name" type="text" maxlength="26" placeholder="e.g. Chloe Chan (7B)"
            class="w-full px-3.5 py-2 rounded-xl border-2 border-amber-300 focus:border-orange-500 focus:outline-none text-center sm:text-left font-bold text-slate-800 bg-white" />
        </div>

        <!-- 4 Dish Selection Cards -->
        <div id="dish-menu-grid" class="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
          <!-- Populated dynamically by JS -->
        </div>

        <div class="text-center pt-1">
          <button id="btn-start-dish" onclick="startSelectedDish()" class="btn-bubble bg-gradient-to-b from-emerald-400 to-emerald-600 text-white game-font text-xl sm:text-2xl font-bold px-8 py-3.5 rounded-2xl border-b-4 border-emerald-800 pulse-ring cursor-pointer">
            Start Cooking Selected Dish! 🥢
          </button>
        </div>
      </section>

      <!-- ==================== SCREEN 1: STEP 1 MISE EN PLACE & SAFETY ==================== -->
      <section id="screen-step1" class="hidden p-5 sm:p-7 space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-2 border-b-2 border-amber-100 pb-3">
          <div>
            <span class="bg-amber-500 text-white text-xs font-bold px-3 py-1 rounded-full">STEP 1 OF 4</span>
            <h2 id="step1-title" class="text-2xl sm:text-3xl font-bold text-slate-800 mt-1">Mise en Place & Kitchen Safety</h2>
          </div>
          <div class="text-right text-xs sm:text-sm font-bold text-amber-700 bg-amber-50 px-3 py-1.5 rounded-xl border border-amber-200">
            Prep: <span id="prep-count">0</span>/<span id="prep-total">5</span> • Safety: <span id="safety-count">0</span>/3
          </div>
        </div>

        <!-- Part A: Dish-Specific Kitchen Safety Checklist -->
        <div class="bg-rose-50 border-2 border-rose-200 rounded-2xl p-4">
          <h3 class="text-base sm:text-lg font-bold text-rose-800 mb-2 flex items-center gap-2">
            <span>🛡️</span> First: Tap All 3 Dish Safety Checks (+50 pts each!)
          </h3>
          <div id="safety-grid" class="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
            <!-- Populated dynamically per dish -->
          </div>
        </div>

        <!-- Part B: Ingredient Prep Station (Includes Color-Coded Board Indicators) -->
        <div class="bg-amber-50 border-2 border-amber-200 rounded-2xl p-4">
          <div class="flex flex-wrap items-center justify-between gap-2 mb-2.5">
            <h3 class="text-base sm:text-lg font-bold text-amber-900 flex items-center gap-2">
              <span>🔪</span> Second: Tap Each Ingredient 3 Times to Prep!
            </h3>
            <span id="board-legend" class="text-xs font-bold bg-white px-2.5 py-1 rounded-lg border border-amber-300 text-slate-700">
              🟢 Green Board: Veg • 🔴 Red Board: Raw Meat
            </span>
          </div>
          <div id="ingredients-grid" class="grid grid-cols-2 sm:grid-cols-5 gap-3">
            <!-- Populated dynamically per dish -->
          </div>
        </div>

        <!-- Teacher Tip & Next Button -->
        <div class="flex flex-col sm:flex-row items-center justify-between gap-3 pt-2">
          <p id="step1-hint" class="text-sm font-bold text-emerald-700 bg-emerald-50 px-3.5 py-2 rounded-xl border border-emerald-200 w-full sm:w-auto">
            💡 Teacher Tip: Complete all 3 safety checks and prep every ingredient first!
          </p>
          <button id="btn-to-step2" onclick="goToStep(2)" disabled class="btn-bubble bg-gradient-to-b from-orange-400 to-orange-600 text-white game-font text-lg font-bold px-6 py-3 rounded-2xl border-b-4 border-orange-800 w-full sm:w-auto shrink-0">
            Next: Start Cooking ➡️
          </button>
        </div>
      </section>

      <!-- ==================== SCREEN 2: STEP 2 PRIMARY COOKING SKILL ==================== -->
      <section id="screen-step2" class="hidden p-5 sm:p-7 space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-2 border-b-2 border-amber-100 pb-3">
          <div>
            <span class="bg-amber-500 text-white text-xs font-bold px-3 py-1 rounded-full">STEP 2 OF 4</span>
            <h2 id="step2-title" class="text-2xl sm:text-3xl font-bold text-slate-800 mt-1">Primary Cooking Action</h2>
          </div>
          <span id="step2-goal-badge" class="text-xs sm:text-sm font-bold text-orange-700 bg-orange-50 px-3 py-1.5 rounded-xl border border-orange-200">
            Goal: Hit the Target Zone!
          </span>
        </div>

        <!-- Interactive HTML5 Canvas Cooking Stage -->
        <div class="bg-slate-800 rounded-3xl p-4 sm:p-5 text-white relative overflow-hidden border-4 border-slate-700 shadow-inner">
          <div id="wok2-feedback" class="absolute inset-0 flex items-center justify-center pointer-events-none z-20"></div>

          <div class="flex flex-col sm:flex-row items-center justify-around gap-4">
            <!-- HTML5 Canvas for Step 2 -->
            <div id="wok2-visual" class="relative w-52 h-52 sm:w-56 sm:h-56 flex items-center justify-center">
              <canvas id="canvas-step2" class="w-full h-full rounded-2xl"></canvas>
            </div>

            <!-- Precision Gauge & Thermometer / Doneness Meter -->
            <div class="w-full sm:w-72 space-y-3 bg-slate-900/85 p-4 rounded-2xl border border-slate-600">
              <div>
                <div class="flex justify-between text-xs font-bold mb-1">
                  <span id="gauge2-label" class="text-amber-300">COOKING GAUGE</span>
                  <span id="gauge2-value" class="text-slate-200">Ready</span>
                </div>
                <div class="w-full h-6 bg-slate-700 rounded-full overflow-hidden p-0.5 border border-slate-500 relative">
                  <!-- Sweet Spot Marker -->
                  <div id="gauge2-zone" class="absolute top-0 bottom-0 left-[65%] w-[23%] bg-emerald-500/45 border-x-2 border-emerald-400 z-10"></div>
                  <div id="gauge2-bar" class="h-full w-0 bg-gradient-to-r from-yellow-300 via-amber-400 to-orange-500 rounded-full transition-all duration-100"></div>
                </div>
                <div class="flex justify-between text-[10px] text-slate-400 mt-1 font-bold">
                  <span id="gauge2-min">Start</span>
                  <span id="gauge2-target" class="text-emerald-400">★ Target Zone ★</span>
                  <span id="gauge2-max">Overdone!</span>
                </div>
              </div>

              <div id="step2-fact-box" class="bg-slate-800 p-2.5 rounded-xl border border-slate-700 text-xs text-sky-200">
                🌡️ Food Science Tip loading...
              </div>

              <p id="step2-instruction" class="text-xs sm:text-sm text-amber-100 leading-relaxed">
                Follow the numbered buttons below!
              </p>
            </div>
          </div>
        </div>

        <!-- Step 2 Action Controls (Dynamically labeled per dish) -->
        <div class="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
          <button id="btn-s2-1" onclick="handleStep2Btn(1)" class="btn-bubble bg-amber-400 hover:bg-amber-300 text-amber-950 font-bold py-3 px-3 rounded-2xl border-b-4 border-amber-600 text-xs sm:text-sm">
            1. Action 1
          </button>
          <button id="btn-s2-2" onclick="handleStep2Btn(2)" disabled class="btn-bubble bg-yellow-400 hover:bg-yellow-300 text-yellow-950 font-bold py-3 px-3 rounded-2xl border-b-4 border-yellow-600 text-xs sm:text-sm">
            2. Action 2
          </button>
          <button id="btn-s2-3" onclick="handleStep2Btn(3)" disabled class="btn-bubble bg-orange-500 hover:bg-orange-400 text-white font-bold py-3 px-3 rounded-2xl border-b-4 border-orange-700 text-xs sm:text-sm">
            3. Action 3
          </button>
          <button id="btn-s2-4" onclick="handleStep2Btn(4)" disabled class="btn-bubble bg-emerald-500 hover:bg-emerald-400 text-white font-bold py-3 px-3 rounded-2xl border-b-4 border-emerald-700 text-xs sm:text-sm">
            4. Finish Step
          </button>
        </div>
      </section>

      <!-- ==================== SCREEN 3: STEP 3 COMBINING / SIMMERING / FLIPPING ==================== -->
      <section id="screen-step3" class="hidden p-5 sm:p-7 space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-2 border-b-2 border-amber-100 pb-3">
          <div>
            <span class="bg-amber-500 text-white text-xs font-bold px-3 py-1 rounded-full">STEP 3 OF 4</span>
            <h2 id="step3-title" class="text-2xl sm:text-3xl font-bold text-slate-800 mt-1">Combining & Stir-Frying</h2>
          </div>
          <span id="step3-goal-badge" class="text-xs sm:text-sm font-bold text-emerald-700 bg-emerald-50 px-3 py-1.5 rounded-xl border border-emerald-200">
            Goal: Reach 100%!
          </span>
        </div>

        <!-- HTML5 Canvas Stage 3 -->
        <div class="bg-slate-800 rounded-3xl p-4 sm:p-5 text-white relative overflow-hidden border-4 border-slate-700">
          <div id="wok3-feedback" class="absolute inset-0 flex items-center justify-center pointer-events-none z-20"></div>

          <div class="flex flex-col sm:flex-row items-center justify-around gap-4">
            <div id="wok3-visual" class="relative w-52 h-52 sm:w-56 sm:h-56 flex items-center justify-center">
              <canvas id="canvas-step3" class="w-full h-full rounded-2xl"></canvas>
            </div>

            <div class="w-full sm:w-72 space-y-3 bg-slate-900/85 p-4 rounded-2xl border border-slate-600">
              <div>
                <div class="flex justify-between text-xs font-bold mb-1">
                  <span id="gauge3-label" class="text-sky-300">COOKING PROGRESS</span>
                  <span id="gauge3-percent" class="text-amber-300">0%</span>
                </div>
                <div class="w-full h-5 bg-slate-700 rounded-full overflow-hidden p-0.5 border border-slate-500">
                  <div id="gauge3-bar" class="h-full w-0 bg-gradient-to-r from-sky-400 via-emerald-400 to-amber-400 rounded-full transition-all duration-150"></div>
                </div>
              </div>

              <div id="step3-fact-box" class="bg-slate-800 p-2.5 rounded-xl border border-slate-700 text-xs text-slate-200">
                🔬 Food Science Fact loading...
              </div>

              <p id="step3-instruction" class="text-xs sm:text-sm text-amber-100">
                Follow the 3 steps below!
              </p>
            </div>
          </div>
        </div>

        <!-- Step 3 Action Controls -->
        <div class="grid grid-cols-1 sm:grid-cols-3 gap-3">
          <button id="btn-s3-1" onclick="handleStep3Btn(1)" class="btn-bubble bg-orange-400 hover:bg-orange-300 text-orange-950 font-bold py-3.5 px-4 rounded-2xl border-b-4 border-orange-600 text-sm sm:text-base">
            1. Add First Item
          </button>
          <button id="btn-s3-2" onclick="handleStep3Btn(2)" disabled class="btn-bubble bg-sky-400 hover:bg-sky-300 text-sky-950 font-bold py-3.5 px-4 rounded-2xl border-b-4 border-sky-600 text-sm sm:text-base">
            2. Add Main Base
          </button>
          <button id="btn-s3-3" onclick="handleStep3Btn(3)" disabled class="btn-bubble bg-emerald-500 hover:bg-emerald-400 text-white font-bold py-3.5 px-4 rounded-2xl border-b-4 border-emerald-700 text-sm sm:text-base">
            3. Cook & Toss!
          </button>
        </div>
      </section>

      <!-- ==================== SCREEN 4: STEP 4 SEASON, GARNISH & SERVE ==================== -->
      <section id="screen-step4" class="hidden p-5 sm:p-7 space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-2 border-b-2 border-amber-100 pb-3">
          <div>
            <span class="bg-amber-500 text-white text-xs font-bold px-3 py-1 rounded-full">STEP 4 OF 4</span>
            <h2 id="step4-title" class="text-2xl sm:text-3xl font-bold text-slate-800 mt-1">Season, Garnish & Serve</h2>
          </div>
          <span class="text-xs sm:text-sm font-bold text-amber-700 bg-amber-50 px-3 py-1.5 rounded-xl border border-amber-200">
            Presentation & Flavor Balance!
          </span>
        </div>

        <!-- HTML5 Canvas Stage 4 (Ceramic Plate/Bowl Plating) -->
        <div class="bg-slate-800 rounded-3xl p-4 sm:p-5 text-white relative overflow-hidden border-4 border-slate-700">
          <div id="wok4-feedback" class="absolute inset-0 flex items-center justify-center pointer-events-none z-20"></div>

          <div class="flex flex-col sm:flex-row items-center justify-around gap-4">
            <div id="wok4-visual" class="relative w-52 h-52 sm:w-56 sm:h-56 flex items-center justify-center">
              <canvas id="canvas-step4" class="w-full h-full rounded-2xl"></canvas>
            </div>

            <div class="w-full sm:w-72 space-y-3 bg-slate-900/85 p-4 rounded-2xl border border-slate-600">
              <h3 class="font-bold text-amber-300 text-sm">Finishing & Plating Checklist:</h3>
              <ul id="step4-checklist" class="space-y-1.5 text-xs sm:text-sm">
                <!-- Populated dynamically per dish -->
              </ul>
            </div>
          </div>
        </div>

        <!-- Step 4 Action Controls -->
        <div class="grid grid-cols-2 sm:grid-cols-5 gap-2">
          <button id="btn-s4-1" onclick="handleStep4Btn(1)" class="btn-bubble bg-yellow-400 hover:bg-yellow-300 text-yellow-950 font-bold py-3 px-2 rounded-2xl border-b-4 border-yellow-600 text-xs sm:text-sm">
            1. Finish 1
          </button>
          <button id="btn-s4-2" onclick="handleStep4Btn(2)" disabled class="btn-bubble bg-amber-600 hover:bg-amber-500 text-white font-bold py-3 px-2 rounded-2xl border-b-4 border-amber-900 text-xs sm:text-sm">
            2. Finish 2
          </button>
          <button id="btn-s4-3" onclick="handleStep4Btn(3)" disabled class="btn-bubble bg-slate-200 hover:bg-white text-slate-900 font-bold py-3 px-2 rounded-2xl border-b-4 border-slate-400 text-xs sm:text-sm">
            3. Finish 3
          </button>
          <button id="btn-s4-4" onclick="handleStep4Btn(4)" disabled class="btn-bubble bg-green-500 hover:bg-green-400 text-white font-bold py-3 px-2 rounded-2xl border-b-4 border-green-700 text-xs sm:text-sm">
            4. Garnish
          </button>
          <button id="btn-s4-plate" onclick="finishDish()" disabled class="col-span-2 sm:col-span-1 btn-bubble bg-gradient-to-b from-rose-500 to-rose-600 text-white font-bold py-3 px-2 rounded-2xl border-b-4 border-rose-800 text-xs sm:text-sm">
            5. Serve Dish! 🍽️
          </button>
        </div>
      </section>

      <!-- ==================== SCREEN 5: FINAL CERTIFICATE / SCORECARD ==================== -->
      <section id="screen-certificate" class="hidden p-5 sm:p-8 text-center">
        <div class="bg-gradient-to-b from-amber-50 via-white to-amber-50 border-4 border-double border-amber-500 rounded-3xl p-5 sm:p-8 shadow-xl relative">
          <div class="inline-block bg-amber-600 text-white text-xs font-bold px-4 py-1 rounded-full uppercase tracking-widest mb-2">
            Sha Tin • Year 7 Food Technology
          </div>
          <h2 class="text-2xl sm:text-3xl font-bold text-amber-800">Certificate of Culinary Achievement</h2>
          <p class="text-slate-500 text-sm mt-1">This certifies that</p>

          <div id="cert-student-name" class="text-2xl sm:text-4xl font-extrabold text-slate-900 my-1.5 underline decoration-amber-400 decoration-4">
            Year 7 Student
          </div>

          <p class="text-slate-600 text-sm sm:text-base max-w-lg mx-auto">
            has successfully completed Mr Chan's 4-step practical simulation for <strong id="cert-dish-name" class="text-amber-800">Classic Egg Fried Rice</strong> and earned the rank of:
          </p>

          <!-- Rank Badge -->
          <div class="my-4 inline-flex items-center gap-3 bg-gradient-to-r from-amber-400 to-orange-500 text-white px-6 py-3 rounded-2xl shadow-lg border-2 border-amber-200">
            <span id="cert-rank-icon" class="text-3xl">👨‍🍳</span>
            <div class="text-left">
              <div class="text-xs uppercase font-bold text-amber-100">Awarded Rank</div>
              <div id="cert-rank-title" class="text-xl sm:text-2xl font-bold game-font">Head Chef</div>
            </div>
          </div>

          <!-- Master Multi-Dish Progress Banner -->
          <div id="cert-master-status" class="max-w-lg mx-auto mb-4 bg-purple-50 border-2 border-purple-200 rounded-2xl p-3 text-xs sm:text-sm font-bold text-purple-900">
            🏆 Dishes Mastered: 1 / 4 — Cook all 4 dishes to unlock the Master Multi-Dish Chef Badge!
          </div>

          <!-- Score Breakdown -->
          <div class="grid grid-cols-3 gap-2 sm:gap-4 max-w-lg mx-auto my-4 text-center">
            <div class="bg-emerald-50 border border-emerald-200 p-3 rounded-2xl">
              <div class="text-xs font-bold text-emerald-700">Safety Bonus</div>
              <div id="cert-safety-score" class="text-lg sm:text-xl font-extrabold text-emerald-800">+150</div>
            </div>
            <div class="bg-amber-50 border border-amber-200 p-3 rounded-2xl">
              <div class="text-xs font-bold text-amber-700">Technique</div>
              <div id="cert-technique-quality" class="text-base sm:text-lg font-extrabold text-amber-800">Fluffy!</div>
            </div>
            <div class="bg-orange-50 border border-orange-200 p-3 rounded-2xl">
              <div class="text-xs font-bold text-orange-700">Dish Score</div>
              <div id="cert-total-score" class="text-lg sm:text-xl font-extrabold text-orange-800">650</div>
            </div>
          </div>

          <p id="cert-teacher-comment" class="text-sm italic text-slate-600 bg-amber-100/60 p-3 rounded-xl max-w-lg mx-auto mb-5">
            "Brilliant mise en place, safe wok handling, and golden results!" — Mr Chan
          </p>

          <div id="no-print-controls" class="flex flex-wrap justify-center gap-3">
            <button onclick="returnToMenu()" class="btn-bubble bg-gradient-to-b from-emerald-500 to-emerald-600 text-white game-font text-base sm:text-lg font-bold px-6 py-3 rounded-2xl border-b-4 border-emerald-800 cursor-pointer">
              Cook Another Dish! 🍽️
            </button>
            <button onclick="replayCurrentDish()" class="btn-bubble bg-gradient-to-b from-amber-400 to-orange-500 text-white game-font text-base sm:text-lg font-bold px-5 py-3 rounded-2xl border-b-4 border-orange-700 cursor-pointer">
              Replay Dish 🔄
            </button>
            <button onclick="window.print()" class="btn-bubble bg-slate-700 hover:bg-slate-600 text-white game-font text-base sm:text-lg font-bold px-5 py-3 rounded-2xl border-b-4 border-slate-900 cursor-pointer">
              Print / Save PDF 🖨️
            </button>
          </div>
        </div>
      </section>

    </div>
  </main>

  <footer class="text-center text-xs font-bold text-amber-900/75 py-3 px-4">
    Mr Chan's Year 7 Food Technology Practical Lab • Sha Tin, Hong Kong
  </footer>

  <script>
    // ==================== WEB AUDIO SYNTHESIZER (NO EXTERNAL URLS) ====================
    let soundEnabled = true;
    let audioCtx = null;

    function initAudio() {
      if (!audioCtx) {
        const AudioContext = window.AudioContext || window.webkitAudioContext;
        if (AudioContext) audioCtx = new AudioContext();
      }
      if (audioCtx && audioCtx.state === 'suspended') {
        audioCtx.resume();
      }
    }

    function toggleSound() {
      soundEnabled = !soundEnabled;
      document.getElementById('btn-sound').textContent = soundEnabled ? '🔊' : '🔇';
    }

    function playSound(type) {
      if (!soundEnabled) return;
      initAudio();
      if (!audioCtx) return;

      const now = audioCtx.currentTime;
      const osc = audioCtx.createOscillator();
      const gain = audioCtx.createGain();
      osc.connect(gain);
      gain.connect(audioCtx.destination);

      if (type === 'pop') {
        osc.type = 'sine';
        osc.frequency.setValueAtTime(520, now);
        osc.frequency.exponentialRampToValueAtTime(880, now + 0.08);
        gain.gain.setValueAtTime(0.15, now);
        gain.gain.exponentialRampToValueAtTime(0.01, now + 0.09);
        osc.start(now);
        osc.stop(now + 0.09);
      } else if (type === 'chop') {
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(220, now);
        osc.frequency.exponentialRampToValueAtTime(90, now + 0.07);
        gain.gain.setValueAtTime(0.2, now);
        gain.gain.exponentialRampToValueAtTime(0.01, now + 0.08);
        osc.start(now);
        osc.stop(now + 0.08);
      } else if (type === 'sizzle') {
        // White noise burst for sizzle
        const bufferSize = audioCtx.sampleRate * 0.25;
        const buffer = audioCtx.createBuffer(1, bufferSize, audioCtx.sampleRate);
        const data = buffer.getChannelData(0);
        for (let i = 0; i < bufferSize; i++) data[i] = Math.random() * 2 - 1;
        const noise = audioCtx.createBufferSource();
        noise.buffer = buffer;
        const filter = audioCtx.createBiquadFilter();
        filter.type = 'bandpass';
        filter.frequency.value = 3200;
        noise.connect(filter);
        filter.connect(gain);
        gain.gain.setValueAtTime(0.12, now);
        gain.gain.exponentialRampToValueAtTime(0.005, now + 0.24);
        noise.start(now);
        noise.stop(now + 0.25);
      } else if (type === 'success') {
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(523.25, now); // C5
        osc.frequency.setValueAtTime(659.25, now + 0.1); // E5
        osc.frequency.setValueAtTime(783.99, now + 0.2); // G5
        gain.gain.setValueAtTime(0.18, now);
        gain.gain.exponentialRampToValueAtTime(0.01, now + 0.38);
        osc.start(now);
        osc.stop(now + 0.38);
      }
    }

    // ==================== 4 COMPLETE RECIPE DEFINITIONS ====================
    const RECIPES = {
      fried_rice: {
        id: 'fried_rice',
        title: 'Classic Egg Fried Rice',
        subtitle: 'Yangzhou-Style Veg & Egg Fried Rice',
        emoji: '🍚',
        tag: 'Wok Control & Cold Rice Safety',
        color: 'amber',
        boardLegend: '🟢 Green Board: Veg • 🟡 Yellow Board: Cooked/Prep',
        safety: [
          { id: 'hands', icon: '🧼', title: 'Wash Hands & Apron', desc: 'Soap & warm water' },
          { id: 'rice_temp', icon: '❄️', title: 'Cold Fridge Rice (<5°C)', desc: 'Prevents Bacillus cereus' },
          { id: 'handle', icon: '🍳', title: 'Wok Handle Inward', desc: 'Safe hob positioning' }
        ],
        ingredients: [
          { name: 'Cold Jasmine Rice', action: 'Loosen', emoji: '🍚', board: '🟡' },
          { name: '2 Fresh Eggs', action: 'Beat', emoji: '🥚', board: '🟡' },
          { name: 'Spring Onion', action: 'Slice', emoji: '🧅', board: '🟢' },
          { name: 'Diced Carrots', action: 'Dice', emoji: '🥕', board: '🟢' },
          { name: 'Sweetcorn', action: 'Drain', emoji: '🌽', board: '🟢' }
        ],
        step2: {
          title: 'Soft-Scramble the Eggs',
          goalBadge: 'Target: Fluffy Golden Curds (65%–88%)',
          gaugeLabel: 'EGG CURD DONENESS',
          minText: 'Liquid',
          targetText: '★ Fluffy Zone ★',
          maxText: 'Dry/Burnt',
          zoneLeft: 65,
          zoneWidth: 23,
          autoRate: 1.7,
          tapBoost: 7,
          fact: '🔬 Food Science: Egg proteins coagulate between 62°C–70°C. Removing them while glossy keeps them tender!',
          instruction: '1️⃣ Heat oil, 2️⃣ Pour beaten eggs, 3️⃣ Stir rapidly into curds, 4️⃣ Remove in the green Fluffy Zone!',
          btns: ['1. Heat Oil 🫗', '2. Pour Eggs 🥚', '3. Stir Curds 🥄', '4. Remove Eggs ✅'],
          vessel: 'wok',
          foodType: 'eggs'
        },
        step3: {
          title: 'Stir-Fry Veg & Cold Jasmine Rice',
          goalBadge: 'Goal: Separate Every Rice Clump (100%)',
          gaugeLabel: 'RICE GRAIN SEPARATION',
          fact: '❄️ Why Cold Rice? Chilling cooked rice firms up starch granules (retrogradation) so grains fry separately without turning mushy.',
          instruction: '1️⃣ Stir-fry carrots & corn, 2️⃣ Add cold rice, 3️⃣ Press and toss until all clumps separate!',
          btns: ['1. Add Veg 🥕🌽', '2. Add Cold Rice 🍚', '3. Press & Toss! 🥢'],
          vessel: 'wok',
          foodType: 'fried_rice'
        },
        step4: {
          title: 'Season Around Rim & Plate',
          checklist: [
            'Return fluffy scrambled eggs to wok',
            'Drizzle light soy sauce around hot wok rim',
            'Add a pinch of white pepper',
            'Turn off heat & fold in spring onions'
          ],
          btns: ['1. Return Eggs 🍳', '2. Rim Soy Sauce 🫗', '3. White Pepper 🧂', '4. Spring Onion 🧅'],
          plateType: 'bowl_fried_rice'
        }
      },

      tomato_egg: {
        id: 'tomato_egg',
        title: 'Tomato & Egg Stir-Fry',
        subtitle: 'Classic Hong Kong Homestyle Comfort Dish',
        emoji: '🍅',
        tag: 'Knife Bridge Hold & Glossy Sauce',
        color: 'rose',
        boardLegend: '🟢 Green Board: Tomatoes & Spring Onion',
        safety: [
          { id: 'hands', icon: '🧼', title: 'Wash Hands & Tie Hair', desc: 'Hygiene standard' },
          { id: 'knife', icon: '🔪', title: 'Bridge Hold & Claw Grip', desc: 'Safe tomato wedging' },
          { id: 'handle', icon: '🍳', title: 'Wok Handle Inward', desc: 'Prevent hot sauce spills' }
        ],
        ingredients: [
          { name: 'Ripe Tomatoes', action: 'Wedge', emoji: '🍅', board: '🟢' },
          { name: '3 Eggs + Pinch Salt', action: 'Whisk', emoji: '🥚', board: '🟡' },
          { name: 'Spring Onion', action: 'Chop', emoji: '🧅', board: '🟢' },
          { name: 'Ketchup & Sugar', action: 'Mix', emoji: '🥫', board: '🟡' },
          { name: 'Cornstarch Slurry', action: 'Stir', emoji: '🥣', board: '🟡' }
        ],
        step2: {
          title: 'Velvety Soft-Scrambled Eggs',
          goalBadge: 'Target: Silky Ribbon Curds (65%–88%)',
          gaugeLabel: 'SILKY EGG TEXTURE',
          minText: 'Runny',
          targetText: '★ Silky Ribbons ★',
          maxText: 'Rubbery',
          zoneLeft: 65,
          zoneWidth: 23,
          autoRate: 1.8,
          tapBoost: 7,
          fact: '🔬 Food Science: Whisking a pinch of salt and a splash of water into eggs helps keep the curds extra juicy and tender!',
          instruction: '1️⃣ Heat oil, 2️⃣ Pour egg mixture, 3️⃣ Push gently into big ribbons, 4️⃣ Remove while glossy!',
          btns: ['1. Heat Oil 🫗', '2. Pour Eggs 🥚', '3. Push Ribbons 🥄', '4. Remove Eggs ✅'],
          vessel: 'wok',
          foodType: 'eggs'
        },
        step3: {
          title: 'Simmer Glossy Tomato Sauce',
          goalBadge: 'Goal: Rich Jammy Tomato Sauce (100%)',
          gaugeLabel: 'TOMATO SAUCE REDUCTION',
          fact: '🍅 Food Science: Cooking tomatoes softens cell walls and releases natural umami (glutamates) and lycopene!',
          instruction: '1️⃣ Add tomato wedges, 2️⃣ Add ketchup, sugar & splash of water, 3️⃣ Simmer & thicken into a glossy sauce!',
          btns: ['1. Add Tomatoes 🍅', '2. Add Sauce Mix 🥫', '3. Simmer Sauce! 🔥'],
          vessel: 'wok',
          foodType: 'tomato_sauce'
        },
        step4: {
          title: 'Fold Eggs Gently & Plate',
          checklist: [
            'Return silky eggs into the tomato sauce',
            'Drizzle cornstarch slurry for glossy shine',
            'Fold gently (do not smash the eggs!)',
            'Garnish with fresh green spring onions'
          ],
          btns: ['1. Return Eggs 🍳', '2. Glossy Slurry 🥣', '3. Gentle Fold 🥢', '4. Spring Onion 🧅'],
          plateType: 'plate_tomato_egg'
        }
      },

      chicken_noodles: {
        id: 'chicken_noodles',
        title: 'Chicken & Corn Chow Mein',
        subtitle: 'Stir-Fried Egg Noodles with Tender Chicken',
        emoji: '🍜',
        tag: 'Cross-Contamination & 75°C Core Temp',
        color: 'orange',
        boardLegend: '🔴 RED Board: Raw Chicken • 🟢 GREEN Board: Veg',
        safety: [
          { id: 'boards', icon: '🟥', title: 'Red Board for Raw Chicken', desc: 'Prevent cross-contamination' },
          { id: 'wash_knife', icon: '🧼', title: 'Sanitize Hands & Utensils', desc: 'After handling raw poultry' },
          { id: 'temp75', icon: '🌡️', title: 'Cook Chicken to ≥75°C', desc: 'Destroy Salmonella bacteria' }
        ],
        ingredients: [
          { name: 'Chicken Strips', action: 'Slice (Red)', emoji: '🍗', board: '🔴' },
          { name: 'Egg Noodles', action: 'Loosen', emoji: '🍜', board: '🟡' },
          { name: 'Sweetcorn', action: 'Drain', emoji: '🌽', board: '🟢' },
          { name: 'Choy Sum / Veg', action: 'Chop (Green)', emoji: '🥬', board: '🟢' },
          { name: 'Soy-Oyster Sauce', action: 'Whisk', emoji: '🫙', board: '🟡' }
        ],
        step2: {
          title: 'Sear Chicken to Safe 75°C Core Temp',
          goalBadge: 'Target: Safe 75°C–85°C Core Temperature',
          gaugeLabel: 'CORE THERMOMETER (°C)',
          minText: '20°C Raw',
          targetText: '★ 75°C+ SAFE ★',
          maxText: 'Dry/Burnt',
          zoneLeft: 68,
          zoneWidth: 22,
          autoRate: 1.5,
          tapBoost: 8,
          fact: '🌡️ Food Safety Law: Poultry must reach a core temperature of at least 75°C (no pink meat, clear juices) to kill harmful bacteria!',
          instruction: '1️⃣ Heat wok oil, 2️⃣ Add marinated chicken strips, 3️⃣ Stir-fry until thermometer hits 75°C+, 4️⃣ Confirm Safe Temp!',
          btns: ['1. Heat Oil 🫗', '2. Sear Chicken 🍗', '3. Stir-Fry Heat 🔥', '4. Check ≥75°C 🌡️'],
          vessel: 'wok',
          foodType: 'chicken'
        },
        step3: {
          title: 'Toss Egg Noodles & Vegetables',
          goalBadge: 'Goal: Evenly Coated Springy Noodles (100%)',
          gaugeLabel: 'NOODLE STIR-FRY TOSS',
          fact: '🍜 Technique Tip: Lifting and tossing noodles with chopsticks/spatula prevents sticking and gives authentic wok aroma.',
          instruction: '1️⃣ Add choy sum & sweetcorn, 2️⃣ Add loosened egg noodles, 3️⃣ Toss vigorously over high heat!',
          btns: ['1. Add Veg & Corn 🥬🌽', '2. Add Noodles 🍜', '3. Toss in Wok! 🥢'],
          vessel: 'wok',
          foodType: 'noodles'
        },
        step4: {
          title: 'Glaze with Soy-Oyster Sauce & Serve',
          checklist: [
            'Pour savory soy-oyster sauce over noodles',
            'Toss until every strand is golden brown',
            'Add a dash of toasted sesame oil',
            'Top with toasted sesame seeds & serve'
          ],
          btns: ['1. Oyster Sauce 🫙', '2. Toss Glaze 🥢', '3. Sesame Oil 💧', '4. Sesame Seeds ✨'],
          plateType: 'plate_noodles'
        }
      },

      hk_french_toast: {
        id: 'hk_french_toast',
        title: 'Hong Kong French Toast',
        subtitle: 'Cha Chaan Teng Classic (Sai Do Si 西多士)',
        emoji: '🍞',
        tag: 'Allergen Check & Golden Pan-Frying',
        color: 'yellow',
        boardLegend: '🟡 Yellow Board: Bread & Assembly • ⚠️ Nut Allergen Check',
        safety: [
          { id: 'allergen', icon: '🥜', title: 'Check Peanut Allergies', desc: 'Ask classmates before using' },
          { id: 'hands', icon: '🧼', title: 'Wash Hands After Raw Egg', desc: 'Prevent egg cross-contamination' },
          { id: 'pan_heat', icon: '🔥', title: 'Medium Heat & Pan Handle', desc: 'Prevent oil splatter & burning' }
        ],
        ingredients: [
          { name: '2 Thick Bread Slices', action: 'Trim Crust', emoji: '🍞', board: '🟡' },
          { name: 'Creamy Peanut Butter', action: 'Spread', emoji: '🥜', board: '🟡' },
          { name: '2 Eggs + Splash Milk', action: 'Beat Wash', emoji: '🥚', board: '🟡' },
          { name: 'Salted Butter Pat', action: 'Slice', emoji: '🧈', board: '🟡' },
          { name: 'Golden Syrup', action: 'Ready', emoji: '🍯', board: '🟡' }
        ],
        step2: {
          title: 'Soak Sandwich in Egg Wash',
          goalBadge: 'Target: Evenly Coated Bread (65%–88%)',
          gaugeLabel: 'EGG WASH ABSORPTION',
          minText: 'Dry Bread',
          targetText: '★ Evenly Coated ★',
          maxText: 'Too Soggy!',
          zoneLeft: 65,
          zoneWidth: 23,
          autoRate: 1.9,
          tapBoost: 9,
          fact: '🔬 Food Science: Bread acts like a sponge! Dipping all 6 sides quickly coats the outside without making the center fall apart.',
          instruction: '1️⃣ Assemble PB sandwich, 2️⃣ Place in egg wash dish, 3️⃣ Turn to coat all edges, 4️⃣ Lift out in the green zone!',
          btns: ['1. Stack PB Bread 🥪', '2. Dip in Egg 🥚', '3. Coat Edges 🔄', '4. Lift Out ✅'],
          vessel: 'pan',
          foodType: 'toast_dip'
        },
        step3: {
          title: 'Pan-Fry Both Sides Golden Brown',
          goalBadge: 'Goal: Crispy Golden Maillard Crust (100%)',
          gaugeLabel: 'GOLDEN CRUST PROGRESS',
          fact: '🧪 Food Science: The Maillard Reaction between egg proteins and bread sugars creates that delicious golden-brown crust and aroma!',
          instruction: '1️⃣ Melt oil/butter in frying pan, 2️⃣ Place soaked toast in pan, 3️⃣ Fry & flip until both sides are golden brown!',
          btns: ['1. Warm Pan Oil 🫗', '2. Lay Toast in Pan 🍞', '3. Fry & Flip Golden! 🍳'],
          vessel: 'pan',
          foodType: 'toast_fry'
        },
        step4: {
          title: 'Top with Melting Butter & Golden Syrup',
          checklist: [
            'Transfer golden toast onto a warm ceramic plate',
            'Place a square pat of butter right in the center',
            'Drizzle Hong Kong golden syrup over top',
            'Serve warm with a fork and knife!'
          ],
          btns: ['1. Plate Toast 🍽️', '2. Top Butter Pat 🧈', '3. Golden Syrup 🍯', '4. Final Shine ✨'],
          plateType: 'plate_french_toast'
        }
      }
    };

    // ==================== GLOBAL GAME STATE ====================
    const state = {
      selectedDishId: 'fried_rice',
      completedDishes: new Set(),
      studentName: 'Year 7 Student',
      score: 0,
      safetyScore: 0,
      safetyChecks: {},
      ingredients: [],
      // Step 2 state
      s2Step: 0,
      s2Progress: 0,
      s2Timer: null,
      techniqueLabel: 'Golden!',
      // Step 3 state
      s3Step: 0,
      s3Progress: 0,
      // Step 4 state
      s4Done: [false, false, false, false],
      // Canvas animation frame
      animFrame: null,
      tick: 0
    };

    // ==================== INITIALIZATION & DISH MENU ====================
    function renderDishMenu() {
      const grid = document.getElementById('dish-menu-grid');
      grid.innerHTML = '';

      Object.values(RECIPES).forEach(dish => {
        const isSelected = state.selectedDishId === dish.id;
        const isCompleted = state.completedDishes.has(dish.id);

        const card = document.createElement('div');
        card.onclick = () => selectDish(dish.id);
        card.className = `dish-card cursor-pointer rounded-2xl border-3 p-4 text-left relative flex items-start gap-3.5 bg-white shadow-md ${
          isSelected ? 'selected border-orange-500 ring-4 ring-orange-200' : 'border-amber-200 hover:border-amber-400'
        }`;

        card.innerHTML = `
          <div class="text-4xl sm:text-5xl bg-amber-100/80 p-3 rounded-2xl shrink-0 border border-amber-200">
            ${dish.emoji}
          </div>
          <div class="flex-grow min-w-0">
            <div class="flex items-center justify-between gap-1">
              <span class="text-[11px] font-extrabold uppercase tracking-wider text-orange-600 bg-orange-100 px-2 py-0.5 rounded-full">
                ${dish.tag}
              </span>
              ${isCompleted ? '<span class="text-xs font-extrabold bg-emerald-500 text-white px-2 py-0.5 rounded-full">Mastered ✅</span>' : ''}
            </div>
            <h3 class="text-lg sm:text-xl font-bold text-slate-800 mt-1 leading-tight">${dish.title}</h3>
            <p class="text-xs text-slate-500 font-semibold mt-0.5">${dish.subtitle}</p>
          </div>
        `;
        grid.appendChild(card);
      });

      // Update Master Badge banner
      const count = state.completedDishes.size;
      document.getElementById('hud-dishes').textContent = `${count}/4`;
      const banner = document.getElementById('master-badge-banner');
      if (count === 4) {
        banner.textContent = '👑 MASTER MULTI-DISH CHEF UNLOCKED! (4/4)';
        banner.parentElement.classList.replace('bg-amber-100', 'bg-purple-600');
        banner.parentElement.classList.replace('text-amber-900', 'text-white');
      } else {
        banner.textContent = `Dishes Completed: ${count}/4 • Master All 4!`;
      }
    }

    function selectDish(dishId) {
      playSound('pop');
      state.selectedDishId = dishId;
      renderDishMenu();
    }

    function startSelectedDish() {
      initAudio();
      playSound('success');
      const inputName = document.getElementById('student-name').value.trim();
      state.studentName = inputName || 'Year 7 Student';
      setupDishSession(state.selectedDishId);
      goToStep(1);
    }

    function replayCurrentDish() {
      playSound('pop');
      setupDishSession(state.selectedDishId);
      goToStep(1);
    }

    function returnToMenu() {
      clearInterval(state.s2Timer);
      cancelAnimationFrame(state.animFrame);
      ['screen-step1', 'screen-step2', 'screen-step3', 'screen-step4', 'screen-certificate']
        .forEach(id => document.getElementById(id).classList.add('hidden'));
      document.getElementById('step-nav').classList.add('hidden');
      document.getElementById('hud-dish-subtitle').textContent = 'Sha Tin, Hong Kong • Multi-Recipe Practical';
      document.getElementById('screen-intro').classList.remove('hidden');
      renderDishMenu();
    }

    // ==================== SETUP SPECIFIC DISH SESSION ====================
    function setupDishSession(dishId) {
      const recipe = RECIPES[dishId];
      state.score = 0;
      state.safetyScore = 0;
      state.safetyChecks = {};
      recipe.safety.forEach(s => state.safetyChecks[s.id] = false);

      state.ingredients = recipe.ingredients.map(item => ({
        ...item,
        taps: 0,
        maxTaps: 3
      }));

      state.s2Step = 0;
      state.s2Progress = 0;
      clearInterval(state.s2Timer);
      state.techniqueLabel = 'Perfect!';

      state.s3Step = 0;
      state.s3Progress = 0;

      state.s4Done = [false, false, false, false];

      // Update Header Subtitle
      document.getElementById('hud-dish-subtitle').textContent = `${recipe.emoji} ${recipe.title} • Year 7 Lab`;

      // Populate Step 1 UI
      document.getElementById('step1-title').textContent = `${recipe.title}: Prep & Safety`;
      document.getElementById('board-legend').textContent = recipe.boardLegend;
      document.getElementById('prep-total').textContent = state.ingredients.length;
      document.getElementById('btn-to-step2').disabled = true;
      document.getElementById('btn-to-step2').classList.remove('pulse-ring');
      document.getElementById('step1-hint').textContent = '💡 Teacher Tip: Complete all 3 safety checks and prep every ingredient first!';

      renderSafetyCards(recipe);
      renderIngredients();
      updateHUD();
    }

    // ==================== HUD & NAVIGATION ====================
    function updateHUD() {
      document.getElementById('hud-score').textContent = state.score;
      const safeDone = Object.values(state.safetyChecks).filter(Boolean).length;
      document.getElementById('hud-safety').textContent = `${safeDone}/3`;
      const safeEl = document.getElementById('safety-count');
      if (safeEl) safeEl.textContent = safeDone;
    }

    function addScore(points, feedbackContainerId, label) {
      state.score += points;
      updateHUD();
      if (feedbackContainerId && label) {
        const container = document.getElementById(feedbackContainerId);
        if (container) {
          const badge = document.createElement('div');
          badge.className = 'floating-feedback bg-amber-400 text-slate-900 font-extrabold px-4 py-1.5 rounded-full shadow-lg border-2 border-white text-sm sm:text-base';
          badge.textContent = `${label} ${points >= 0 ? '+' + points : points}`;
          container.appendChild(badge);
          setTimeout(() => badge.remove(), 950);
        }
      }
    }

    function shakeVisual(id) {
      const el = document.getElementById(id);
      if (!el) return;
      el.classList.remove('animate-wok-stir');
      void el.offsetWidth;
      el.classList.add('animate-wok-stir');
    }

    function goToStep(stepNum) {
      cancelAnimationFrame(state.animFrame);
      ['screen-intro', 'screen-step1', 'screen-step2', 'screen-step3', 'screen-step4', 'screen-certificate']
        .forEach(id => document.getElementById(id).classList.add('hidden'));

      document.getElementById('step-nav').classList.remove('hidden');

      for (let i = 1; i <= 4; i++) {
        const nav = document.getElementById(`nav-${i}`);
        if (i === stepNum) {
          nav.className = 'py-1 px-2 rounded-lg bg-white text-amber-700 shadow scale-105 transition';
        } else if (i < stepNum) {
          nav.className = 'py-1 px-2 rounded-lg bg-emerald-500 text-white';
        } else {
          nav.className = 'py-1 px-2 rounded-lg bg-amber-900/40 text-amber-100';
        }
      }

      document.getElementById(`screen-step${stepNum}`).classList.remove('hidden');

      if (stepNum === 2) initStep2UI();
      if (stepNum === 3) initStep3UI();
      if (stepNum === 4) initStep4UI();
    }

    // ==================== STEP 1: SAFETY & MISE EN PLACE ====================
    function renderSafetyCards(recipe) {
      const grid = document.getElementById('safety-grid');
      grid.innerHTML = '';

      recipe.safety.forEach(item => {
        const isChecked = state.safetyChecks[item.id];
        const btn = document.createElement('button');
        btn.onclick = () => toggleSafety(item.id);
        btn.className = `btn-bubble rounded-xl p-3 text-left flex items-center gap-2.5 border-2 cursor-pointer ${
          isChecked
            ? 'bg-emerald-100 border-emerald-500'
            : 'bg-white hover:bg-rose-100 border-rose-300'
        }`;

        btn.innerHTML = `
          <span class="text-2xl">${item.icon}</span>
          <div>
            <div class="font-bold text-sm text-slate-800">${item.title}</div>
            <div class="text-xs ${isChecked ? 'text-emerald-700 font-bold' : 'text-slate-500'}">
              ${isChecked ? 'Checked! +50 pts ✅' : item.desc}
            </div>
          </div>
        `;
        grid.appendChild(btn);
      });
    }

    function toggleSafety(id) {
      if (state.safetyChecks[id]) return;
      playSound('pop');
      state.safetyChecks[id] = true;
      state.safetyScore += 50;
      addScore(50);
      renderSafetyCards(RECIPES[state.selectedDishId]);
      checkStep1Complete();
    }

    function renderIngredients() {
      const grid = document.getElementById('ingredients-grid');
      grid.innerHTML = '';
      let doneCount = 0;

      state.ingredients.forEach((item, idx) => {
        const isDone = item.taps >= item.maxTaps;
        if (isDone) doneCount++;

        const card = document.createElement('button');
        card.onclick = () => prepIngredient(idx);
        card.className = `btn-bubble p-3 rounded-2xl border-2 text-center flex flex-col items-center justify-between cursor-pointer ${
          isDone
            ? 'bg-emerald-100 border-emerald-500 text-emerald-900'
            : 'bg-white border-amber-300 hover:bg-amber-100 text-slate-800'
        }`;

        card.innerHTML = `
          <div class="w-full flex justify-between items-center text-[10px] font-bold">
            <span class="bg-slate-100 px-1.5 py-0.5 rounded">${item.board} Board</span>
            <span>${item.taps}/${item.maxTaps}</span>
          </div>
          <span class="text-3xl sm:text-4xl my-1">${item.emoji}</span>
          <div class="font-bold text-xs sm:text-sm leading-tight">${item.name}</div>
          <div class="text-[11px] font-bold mt-1 ${isDone ? 'text-emerald-700' : 'text-amber-600'}">
            ${isDone ? 'Prepped! ✅' : `Tap to ${item.action}`}
          </div>
          <div class="w-full h-2 bg-slate-200 rounded-full mt-1.5 overflow-hidden">
            <div class="h-full bg-emerald-500 transition-all" style="width: ${(item.taps / item.maxTaps) * 100}%"></div>
          </div>
        `;
        grid.appendChild(card);
      });

      document.getElementById('prep-count').textContent = doneCount;
      checkStep1Complete();
    }

    function prepIngredient(idx) {
      const item = state.ingredients[idx];
      if (item.taps >= item.maxTaps) return;
      playSound('chop');
      item.taps++;
      addScore(item.taps === item.maxTaps ? 30 : 5);
      renderIngredients();
    }

    function checkStep1Complete() {
      const allSafe = Object.values(state.safetyChecks).every(Boolean);
      const allPrepped = state.ingredients.every(i => i.taps >= i.maxTaps);
      const nextBtn = document.getElementById('btn-to-step2');

      if (allSafe && allPrepped) {
        nextBtn.disabled = false;
        nextBtn.classList.add('pulse-ring');
        document.getElementById('step1-hint').textContent = '🎉 Brilliant Mise en Place! Everything is prepped and safe. Ready for the stove!';
      }
    }

    // ==================== STEP 2: PRIMARY COOKING WITH PRECISION GAUGE ====================
    function initStep2UI() {
      const s2 = RECIPES[state.selectedDishId].step2;
      document.getElementById('step2-title').textContent = s2.title;
      document.getElementById('step2-goal-badge').textContent = s2.goalBadge;
      document.getElementById('gauge2-label').textContent = s2.gaugeLabel;
      document.getElementById('gauge2-min').textContent = s2.minText;
      document.getElementById('gauge2-target').textContent = s2.targetText;
      document.getElementById('gauge2-max').textContent = s2.maxText;
      document.getElementById('step2-fact-box').textContent = s2.fact;
      document.getElementById('step2-instruction').textContent = s2.instruction;

      const zone = document.getElementById('gauge2-zone');
      zone.style.left = `${s2.zoneLeft}%`;
      zone.style.width = `${s2.zoneWidth}%`;

      document.getElementById('gauge2-bar').style.width = '0%';
      document.getElementById('gauge2-value').textContent = 'Ready';

      for (let i = 1; i <= 4; i++) {
        const btn = document.getElementById(`btn-s2-${i}`);
        btn.textContent = s2.btns[i - 1];
        btn.disabled = i !== 1;
      }

      startCanvasLoop(2);
    }

    function handleStep2Btn(btnNum) {
      const s2 = RECIPES[state.selectedDishId].step2;

      if (btnNum === 1 && state.s2Step === 0) {
        state.s2Step = 1;
        playSound('sizzle');
        shakeVisual('wok2-visual');
        document.getElementById('btn-s2-1').disabled = true;
        document.getElementById('btn-s2-2').disabled = false;
        document.getElementById('gauge2-value').textContent = 'Prepped & Warm';
        addScore(25, 'wok2-feedback', 'Ready to Cook!');
      } else if (btnNum === 2 && state.s2Step === 1) {
        state.s2Step = 2;
        playSound('sizzle');
        shakeVisual('wok2-visual');
        document.getElementById('btn-s2-2').disabled = true;
        document.getElementById('btn-s2-3').disabled = false;
        document.getElementById('btn-s2-4').disabled = false;
        addScore(25, 'wok2-feedback', 'Cooking Started!');

        state.s2Timer = setInterval(() => {
          state.s2Progress = Math.min(100, state.s2Progress + s2.autoRate);
          updateStep2Gauge();
        }, 150);
      } else if (btnNum === 3 && state.s2Step === 2) {
        playSound('sizzle');
        shakeVisual('wok2-visual');
        state.s2Progress = Math.min(100, state.s2Progress + s2.tapBoost);
        addScore(10, 'wok2-feedback', 'Working Heat!');
        updateStep2Gauge();
      } else if (btnNum === 4 && state.s2Step === 2) {
        clearInterval(state.s2Timer);
        state.s2Step = 3;
        document.getElementById('btn-s2-3').disabled = true;
        document.getElementById('btn-s2-4').disabled = true;

        const minZ = s2.zoneLeft;
        const maxZ = s2.zoneLeft + s2.zoneWidth;

        if (state.s2Progress >= minZ && state.s2Progress <= maxZ) {
          playSound('success');
          state.techniqueLabel = s2.foodType === 'chicken' ? 'Safe 78°C Juicy!' : 'Golden & Spot-On!';
          addScore(130, 'wok2-feedback', '★ Perfect Timing! ★');
        } else if (state.s2Progress < minZ) {
          playSound('pop');
          state.techniqueLabel = 'Slightly Underdone';
          addScore(60, 'wok2-feedback', 'A bit early!');
        } else {
          playSound('pop');
          state.techniqueLabel = 'Slightly Overcooked';
          addScore(55, 'wok2-feedback', 'A bit overdone!');
        }

        setTimeout(() => goToStep(3), 1150);
      }
    }

    function updateStep2Gauge() {
      const s2 = RECIPES[state.selectedDishId].step2;
      const bar = document.getElementById('gauge2-bar');
      const val = document.getElementById('gauge2-value');
      bar.style.width = `${state.s2Progress}%`;

      const minZ = s2.zoneLeft;
      const maxZ = s2.zoneLeft + s2.zoneWidth;

      if (s2.foodType === 'chicken') {
        const tempC = Math.round(20 + (state.s2Progress / 100) * 80);
        if (state.s2Progress < minZ) {
          val.textContent = `${tempC}°C (Keep Cooking)`;
          val.className = 'text-yellow-300';
        } else if (state.s2Progress <= maxZ) {
          val.textContent = `★ ${tempC}°C SAFE! ★`;
          val.className = 'text-emerald-400 font-extrabold';
        } else {
          val.textContent = `${tempC}°C (Getting Dry!)`;
          val.className = 'text-rose-400 font-extrabold';
        }
      } else {
        if (state.s2Progress < minZ) {
          val.textContent = 'Cooking... Keep Going!';
          val.className = 'text-yellow-300';
        } else if (state.s2Progress <= maxZ) {
          val.textContent = '★ IN TARGET ZONE! ★';
          val.className = 'text-emerald-400 font-extrabold';
        } else {
          val.textContent = '⚠️ Getting Overdone!';
          val.className = 'text-rose-400 font-extrabold';
        }
      }
    }

    // ==================== STEP 3: COMBINING / SIMMERING / FLIPPING ====================
    function initStep3UI() {
      const s3 = RECIPES[state.selectedDishId].step3;
      document.getElementById('step3-title').textContent = s3.title;
      document.getElementById('step3-goal-badge').textContent = s3.goalBadge;
      document.getElementById('gauge3-label').textContent = s3.gaugeLabel;
      document.getElementById('gauge3-percent').textContent = '0%';
      document.getElementById('gauge3-bar').style.width = '0%';
      document.getElementById('step3-fact-box').textContent = s3.fact;
      document.getElementById('step3-instruction').textContent = s3.instruction;

      for (let i = 1; i <= 3; i++) {
        const btn = document.getElementById(`btn-s3-${i}`);
        btn.textContent = s3.btns[i - 1];
        btn.disabled = i !== 1;
      }

      startCanvasLoop(3);
    }

    function handleStep3Btn(btnNum) {
      if (btnNum === 1 && state.s3Step === 0) {
        state.s3Step = 1;
        playSound('sizzle');
        shakeVisual('wok3-visual');
        document.getElementById('btn-s3-1').disabled = true;
        document.getElementById('btn-s3-2').disabled = false;
        addScore(40, 'wok3-feedback', 'Sizzling in Pan!');
      } else if (btnNum === 2 && state.s3Step === 1) {
        state.s3Step = 2;
        playSound('sizzle');
        shakeVisual('wok3-visual');
        document.getElementById('btn-s3-2').disabled = true;
        document.getElementById('btn-s3-3').disabled = false;
        addScore(40, 'wok3-feedback', 'Main Ingredient In!');
      } else if (btnNum === 3 && state.s3Step === 2) {
        if (state.s3Progress >= 100) return;
        playSound('sizzle');
        shakeVisual('wok3-visual');
        state.s3Progress = Math.min(100, state.s3Progress + 20);
        document.getElementById('gauge3-bar').style.width = `${state.s3Progress}%`;
        document.getElementById('gauge3-percent').textContent = `${state.s3Progress}%`;
        addScore(15, 'wok3-feedback', 'Great Technique!');

        if (state.s3Progress >= 100) {
          playSound('success');
          document.getElementById('btn-s3-3').disabled = true;
          addScore(60, 'wok3-feedback', 'Step 3 Complete!');
          setTimeout(() => goToStep(4), 1100);
        }
      }
    }

    // ==================== STEP 4: SEASONING, GARNISHING & PLATING ====================
    function initStep4UI() {
      const s4 = RECIPES[state.selectedDishId].step4;
      document.getElementById('step4-title').textContent = s4.title;

      const ul = document.getElementById('step4-checklist');
      ul.innerHTML = '';
      s4.checklist.forEach((text, idx) => {
        const li = document.createElement('li');
        li.id = `chk-s4-${idx}`;
        li.className = 'text-slate-400';
        li.textContent = `⬜ ${idx + 1}. ${text}`;
        ul.appendChild(li);
      });

      for (let i = 1; i <= 4; i++) {
        const btn = document.getElementById(`btn-s4-${i}`);
        btn.textContent = s4.btns[i - 1];
        btn.disabled = i !== 1;
      }

      const plateBtn = document.getElementById('btn-s4-plate');
      plateBtn.disabled = true;
      plateBtn.classList.remove('pulse-ring');

      startCanvasLoop(4);
    }

    function handleStep4Btn(btnNum) {
      const idx = btnNum - 1;
      if (state.s4Done[idx]) return;
      state.s4Done[idx] = true;

      playSound('pop');
      shakeVisual('wok4-visual');

      const s4 = RECIPES[state.selectedDishId].step4;
      const li = document.getElementById(`chk-s4-${idx}`);
      li.textContent = `✅ ${btnNum}. ${s4.checklist[idx]}`;
      li.className = 'text-emerald-400 font-bold';

      document.getElementById(`btn-s4-${btnNum}`).disabled = true;
      addScore(45, 'wok4-feedback', 'Delicious Touch!');

      if (btnNum < 4) {
        document.getElementById(`btn-s4-${btnNum + 1}`).disabled = false;
      } else {
        playSound('success');
        const plateBtn = document.getElementById('btn-s4-plate');
        plateBtn.disabled = false;
        plateBtn.classList.add('pulse-ring');
      }
    }

    // ==================== FINISH & CERTIFICATE ====================
    function finishDish() {
      playSound('success');
      cancelAnimationFrame(state.animFrame);
      addScore(50); // Final plating bonus

      const recipe = RECIPES[state.selectedDishId];
      state.completedDishes.add(recipe.id);
      document.getElementById('hud-dishes').textContent = `${state.completedDishes.size}/4`;

      ['screen-intro', 'screen-step1', 'screen-step2', 'screen-step3', 'screen-step4']
        .forEach(id => document.getElementById(id).classList.add('hidden'));
      document.getElementById('screen-certificate').classList.remove('hidden');

      document.getElementById('cert-student-name').textContent = state.studentName;
      document.getElementById('cert-dish-name').textContent = `${recipe.emoji} ${recipe.title}`;
      document.getElementById('cert-safety-score').textContent = `+${state.safetyScore}`;
      document.getElementById('cert-technique-quality').textContent = state.techniqueLabel;
      document.getElementById('cert-total-score').textContent = state.score;

      const masteredCount = state.completedDishes.size;
      const masterBanner = document.getElementById('cert-master-status');
      if (masteredCount === 4) {
        masterBanner.textContent = '👑 CONGRATULATIONS! You mastered all 4 Year 7 dishes and earned the Sha Tin Master Multi-Dish Badge!';
        masterBanner.className = 'max-w-lg mx-auto mb-4 bg-gradient-to-r from-purple-600 to-indigo-600 text-white rounded-2xl p-3.5 text-xs sm:text-sm font-bold shadow-md';
      } else {
        masterBanner.textContent = `🏆 Dishes Mastered: ${masteredCount} / 4 — Click "Cook Another Dish!" to unlock the Master Multi-Dish Badge!`;
      }

      const rankTitle = document.getElementById('cert-rank-title');
      const rankIcon = document.getElementById('cert-rank-icon');
      const comment = document.getElementById('cert-teacher-comment');

      if (state.score >= 730) {
        rankTitle.textContent = 'Sha Tin Master Head Chef';
        rankIcon.textContent = '👑';
        comment.textContent = `"Outstanding practical work on ${recipe.title}, ${state.studentName}! Top hygiene, accurate heat control, and restaurant-quality plating!" — Mr Chan`;
      } else if (state.score >= 620) {
        rankTitle.textContent = 'Senior Sous Chef';
        rankIcon.textContent = '👨‍🍳';
        comment.textContent = `"Great job cooking ${recipe.title}, ${state.studentName}! Safe kitchen habits and lovely technique. Try hitting the exact green target zone for maximum points!" — Mr Chan`;
      } else {
        rankTitle.textContent = 'Junior Commis Chef';
        rankIcon.textContent = '🥄';
        comment.textContent = `"Well done completing ${recipe.title}, ${state.studentName}! You followed all safety rules. Replay to sharpen your timing gauge!" — Mr Chan`;
      }
    }

    // ==================== HTML5 CANVAS ANIMATIONS (STEPS 2, 3, 4) ====================
    function startCanvasLoop(stepNum) {
      cancelAnimationFrame(state.animFrame);
      const canvas = document.getElementById(`canvas-step${stepNum}`);
      if (!canvas) return;
      const ctx = canvas.getContext('2d');

      function render() {
        state.tick += 0.06;
        // Responsive crisp resolution
        const rect = canvas.getBoundingClientRect();
        if (canvas.width !== Math.floor(rect.width * 2) && rect.width > 0) {
          canvas.width = Math.floor(rect.width * 2);
          canvas.height = Math.floor(rect.height * 2);
        }
        const w = canvas.width || 400;
        const h = canvas.height || 400;
        const cx = w / 2;
        const cy = h / 2 + 12;
        const r = Math.min(w, h) * 0.34;

        ctx.clearRect(0, 0, w, h);

        const recipe = RECIPES[state.selectedDishId];

        if (stepNum === 2 || stepNum === 3) {
          const isPan = (stepNum === 2 ? recipe.step2.vessel : recipe.step3.vessel) === 'pan';
          drawCookingVessel(ctx, cx, cy, r, isPan, state.tick);

          if (stepNum === 2) {
            drawStep2Food(ctx, cx, cy, r, recipe.step2.foodType, state.s2Step, state.s2Progress, state.tick);
          } else {
            drawStep3Food(ctx, cx, cy, r, recipe.step3.foodType, state.s3Step, state.s3Progress, state.tick);
          }

          // Rising steam particles when active
          if ((stepNum === 2 && state.s2Step >= 1) || (stepNum === 3 && state.s3Step >= 1)) {
            drawSteam(ctx, cx, cy - r * 0.3, r, state.tick);
          }
        } else if (stepNum === 4) {
          drawPlatedDish(ctx, cx, cy - 10, r * 1.1, recipe.step4.plateType, state.s4Done, state.tick);
        }

        state.animFrame = requestAnimationFrame(render);
      }

      render();
    }

    function drawCookingVessel(ctx, cx, cy, r, isPan, tick) {
      // Gas Burner Blue Flame Ring
      ctx.save();
      ctx.beginPath();
      ctx.arc(cx, cy, r * 1.16, 0, Math.PI * 2);
      ctx.strokeStyle = isPan ? '#f97316' : '#3b82f6';
      ctx.lineWidth = 8;
      ctx.setLineDash([16, 10]);
      ctx.lineDashOffset = -tick * 12;
      ctx.stroke();
      ctx.restore();

      // Handle (Pointed safely away/upward)
      ctx.fillStyle = '#78350f';
      ctx.beginPath();
      ctx.roundRect(cx - r * 0.14, cy - r * 1.48, r * 0.28, r * 0.55, 14);
      ctx.fill();

      // Wok or Frying Pan Body
      ctx.fillStyle = '#111827';
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, Math.PI * 2);
      ctx.fill();

      ctx.lineWidth = isPan ? 10 : 7;
      ctx.strokeStyle = isPan ? '#9ca3af' : '#4b5563';
      ctx.stroke();

      // Inner Cooking Surface
      ctx.fillStyle = '#1f2937';
      ctx.beginPath();
      ctx.arc(cx, cy, r * 0.86, 0, Math.PI * 2);
      ctx.fill();
    }

    function drawStep2Food(ctx, cx, cy, r, foodType, step, progress, tick) {
      if (step === 0) return;

      // Oil sheen
      ctx.fillStyle = 'rgba(254, 240, 138, 0.28)';
      ctx.beginPath();
      ctx.arc(cx, cy, r * 0.72, 0, Math.PI * 2);
      ctx.fill();

      if (step < 2) return;

      if (foodType === 'eggs') {
        const cookRatio = progress / 100;
        ctx.fillStyle = cookRatio > 0.88 ? '#d97706' : '#facc15';
        const blobs = [
          [-0.25, -0.15, 0.26], [0.22, -0.1, 0.28], [0, 0.22, 0.27], [-0.15, 0.15, 0.22], [0.18, 0.18, 0.2]
        ];
        blobs.forEach(([ox, oy, rad], i) => {
          const wobble = Math.sin(tick * 3 + i) * 4;
          ctx.beginPath();
          ctx.arc(cx + ox * r + wobble, cy + oy * r, r * rad, 0, Math.PI * 2);
          ctx.fill();
        });
      } else if (foodType === 'chicken') {
        // Chicken strips changing from raw pink (#fda4af) to cooked golden-white (#fef3c7 / #f59e0b)
        const cooked = progress >= 68;
        ctx.fillStyle = progress > 90 ? '#b45309' : (cooked ? '#fde68a' : '#fda4af');
        const strips = [
          [-0.3, -0.2, 0.35, 0.14, 0.3], [0.05, -0.25, 0.34, 0.14, -0.2],
          [-0.25, 0.1, 0.36, 0.14, -0.1], [0.08, 0.15, 0.33, 0.14, 0.4]
        ];
        strips.forEach(([ox, oy, w, h, ang], i) => {
          ctx.save();
          ctx.translate(cx + ox * r, cy + oy * r + Math.sin(tick * 3 + i) * 3);
          ctx.rotate(ang);
          ctx.beginPath();
          ctx.roundRect(0, 0, r * w, r * h, 8);
          ctx.fill();
          ctx.restore();
        });
      } else if (foodType === 'toast_dip') {
        // Thick square bread slice soaking in golden egg wash
        ctx.fillStyle = 'rgba(250, 204, 21, 0.55)';
        ctx.beginPath();
        ctx.arc(cx, cy, r * 0.76, 0, Math.PI * 2);
        ctx.fill();

        const soakColor = progress > 88 ? '#eab308' : (progress >= 65 ? '#fde047' : '#fffbeb');
        ctx.fillStyle = soakColor;
        ctx.strokeStyle = '#d97706';
        ctx.lineWidth = 6;
        ctx.beginPath();
        ctx.roundRect(cx - r * 0.42, cy - r * 0.42, r * 0.84, r * 0.84, 16);
        ctx.fill();
        ctx.stroke();
      }
    }

    function drawStep3Food(ctx, cx, cy, r, foodType, step, progress, tick) {
      if (step === 0) return;

      if (foodType === 'fried_rice') {
        // Carrots & Corn
        ctx.fillStyle = '#f97316';
        ctx.fillRect(cx - r * 0.4, cy - r * 0.25, 16, 16);
        ctx.fillRect(cx + r * 0.25, cy + r * 0.15, 16, 16);
        ctx.fillStyle = '#facc15';
        ctx.beginPath();
        ctx.arc(cx + r * 0.2, cy - r * 0.25, 9, 0, Math.PI * 2);
        ctx.arc(cx - r * 0.25, cy + r * 0.25, 9, 0, Math.PI * 2);
        ctx.fill();

        if (step >= 2) {
          ctx.fillStyle = '#f8fafc';
          ctx.beginPath();
          ctx.arc(cx, cy, r * 0.65, 0, Math.PI * 2);
          ctx.fill();

          // Clumps fade away as progress approaches 100
          const clumpAlpha = Math.max(0, 1 - progress / 100);
          if (clumpAlpha > 0.05) {
            ctx.fillStyle = `rgba(203, 213, 225, ${clumpAlpha})`;
            ctx.beginPath();
            ctx.arc(cx - r * 0.2, cy - r * 0.15, r * 0.22, 0, Math.PI * 2);
            ctx.arc(cx + r * 0.22, cy + r * 0.15, r * 0.24, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      } else if (foodType === 'tomato_sauce') {
        // Glossy Red Sauce Expansion
        const sauceRadius = r * (0.45 + (progress / 100) * 0.32);
        if (step >= 2) {
          ctx.fillStyle = '#dc2626';
          ctx.beginPath();
          ctx.arc(cx, cy, sauceRadius, 0, Math.PI * 2);
          ctx.fill();
        }
        // Tomato Wedges
        ctx.fillStyle = '#ef4444';
        for (let i = 0; i < 6; i++) {
          const ang = (i * Math.PI) / 3 + tick * 0.4;
          ctx.beginPath();
          ctx.ellipse(cx + Math.cos(ang) * r * 0.35, cy + Math.sin(ang) * r * 0.35, 22, 12, ang, 0, Math.PI * 2);
          ctx.fill();
        }
      } else if (foodType === 'noodles') {
        // Green Choy Sum & Corn
        ctx.fillStyle = '#22c55e';
        ctx.fillRect(cx - r * 0.35, cy - r * 0.3, 22, 12);
        ctx.fillRect(cx + r * 0.2, cy + r * 0.2, 22, 12);

        if (step >= 2) {
          // Golden Egg Noodle Strands
          ctx.strokeStyle = progress >= 80 ? '#d97706' : '#facc15';
          ctx.lineWidth = 7;
          for (let i = -3; i <= 3; i++) {
            ctx.beginPath();
            ctx.moveTo(cx - r * 0.55, cy + i * 14);
            ctx.bezierCurveTo(
              cx - r * 0.2, cy + i * 14 + Math.sin(tick * 4 + i) * 14,
              cx + r * 0.2, cy + i * 14 - Math.cos(tick * 4 + i) * 14,
              cx + r * 0.55, cy + i * 14
            );
            ctx.stroke();
          }
        }
      } else if (foodType === 'toast_fry') {
        // Oil Sizzle
        ctx.fillStyle = 'rgba(254, 240, 138, 0.3)';
        ctx.beginPath();
        ctx.arc(cx, cy, r * 0.75, 0, Math.PI * 2);
        ctx.fill();

        if (step >= 2) {
          // Bread transitions from pale yellow to rich golden brown (#d97706)
          ctx.fillStyle = progress >= 80 ? '#d97706' : (progress >= 40 ? '#f59e0b' : '#fde047');
          ctx.strokeStyle = '#92400e';
          ctx.lineWidth = 8;
          ctx.beginPath();
          ctx.roundRect(cx - r * 0.44, cy - r * 0.44, r * 0.88, r * 0.88, 18);
          ctx.fill();
          ctx.stroke();
        }
      }
    }

    function drawSteam(ctx, cx, cy, r, tick) {
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.45)';
      ctx.lineWidth = 5;
      ctx.lineCap = 'round';
      for (let i = -1; i <= 1; i++) {
        const offset = ((tick * 25 + (i + 1) * 20) % 50);
        ctx.beginPath();
        ctx.moveTo(cx + i * 35, cy - offset);
        ctx.quadraticCurveTo(cx + i * 35 + 10, cy - offset - 15, cx + i * 35, cy - offset - 30);
        ctx.stroke();
      }
    }

    function drawPlatedDish(ctx, cx, cy, r, plateType, doneArr, tick) {
      // Ceramic Plate / Bowl Rim
      ctx.fillStyle = '#f8fafc';
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, Math.PI * 2);
      ctx.fill();
      ctx.lineWidth = 10;
      ctx.strokeStyle = '#cbd5e1';
      ctx.stroke();

      // Inner Plate Well
      ctx.beginPath();
      ctx.arc(cx, cy, r * 0.78, 0, Math.PI * 2);
      ctx.strokeStyle = '#e2e8f0';
      ctx.lineWidth = 4;
      ctx.stroke();

      if (plateType === 'bowl_fried_rice') {
        // Golden Fried Rice Mound
        ctx.fillStyle = doneArr[1] ? '#fde68a' : '#f8fafc';
        ctx.beginPath();
        ctx.arc(cx, cy, r * 0.62, 0, Math.PI * 2);
        ctx.fill();

        // Carrots & Corn
        ctx.fillStyle = '#f97316';
        ctx.fillRect(cx - 28, cy - 20, 12, 12);
        ctx.fillRect(cx + 22, cy + 14, 12, 12);
        if (doneArr[0]) {
          ctx.fillStyle = '#facc15';
          ctx.beginPath();
          ctx.arc(cx - 12, cy + 18, 12, 0, Math.PI * 2);
          ctx.arc(cx + 18, cy - 16, 12, 0, Math.PI * 2);
          ctx.fill();
        }
        if (doneArr[3]) {
          ctx.fillStyle = '#16a34a';
          for (let i = 0; i < 6; i++) {
            ctx.beginPath();
            ctx.arc(cx + Math.cos(i) * 24, cy + Math.sin(i) * 24, 6, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      } else if (plateType === 'plate_tomato_egg') {
        // Red Tomato Sauce Pool
        ctx.fillStyle = doneArr[1] ? '#b91c1c' : '#ef4444';
        ctx.beginPath();
        ctx.arc(cx, cy, r * 0.62, 0, Math.PI * 2);
        ctx.fill();

        if (doneArr[0]) {
          ctx.fillStyle = '#facc15';
          ctx.beginPath();
          ctx.arc(cx - 18, cy - 10, 22, 0, Math.PI * 2);
          ctx.arc(cx + 20, cy + 12, 24, 0, Math.PI * 2);
          ctx.fill();
        }
        if (doneArr[3]) {
          ctx.fillStyle = '#22c55e';
          ctx.fillRect(cx - 12, cy - 6, 14, 7);
          ctx.fillRect(cx + 8, cy + 6, 14, 7);
        }
      } else if (plateType === 'plate_noodles') {
        // Savory Chow Mein Mound
        ctx.strokeStyle = doneArr[0] ? '#92400e' : '#eab308';
        ctx.lineWidth = 8;
        for (let i = -3; i <= 3; i++) {
          ctx.beginPath();
          ctx.moveTo(cx - r * 0.5, cy + i * 11);
          ctx.quadraticCurveTo(cx, cy + i * 11 - 12, cx + r * 0.5, cy + i * 11);
          ctx.stroke();
        }
        // Chicken & Veg Toppings
        ctx.fillStyle = '#fde68a';
        ctx.fillRect(cx - 24, cy - 18, 22, 11);
        ctx.fillStyle = '#16a34a';
        ctx.fillRect(cx + 10, cy + 10, 20, 10);
        if (doneArr[3]) {
          ctx.fillStyle = '#fef08a';
          for (let i = 0; i < 8; i++) {
            ctx.beginPath();
            ctx.arc(cx + Math.cos(i * 0.8) * 28, cy + Math.sin(i * 0.8) * 28, 3.5, 0, Math.PI * 2);
            ctx.fill();
          }
        }
      } else if (plateType === 'plate_french_toast') {
        if (doneArr[0]) {
          // Golden Sai Do Si Square
          ctx.fillStyle = '#d97706';
          ctx.strokeStyle = '#92400e';
          ctx.lineWidth = 8;
          ctx.beginPath();
          ctx.roundRect(cx - r * 0.45, cy - r * 0.45, r * 0.9, r * 0.9, 16);
          ctx.fill();
          ctx.stroke();
        }
        if (doneArr[2]) {
          // Golden Syrup Drizzle
          ctx.strokeStyle = 'rgba(245, 158, 11, 0.85)';
          ctx.lineWidth = 10;
          ctx.beginPath();
          ctx.moveTo(cx - r * 0.35, cy - r * 0.25);
          ctx.lineTo(cx + r * 0.35, cy + r * 0.25);
          ctx.moveTo(cx + r * 0.35, cy - r * 0.25);
          ctx.lineTo(cx - r * 0.35, cy + r * 0.25);
          ctx.stroke();
        }
        if (doneArr[1]) {
          // Pat of Melting Butter in Center
          ctx.fillStyle = '#fef08a';
          ctx.strokeStyle = '#eab308';
          ctx.lineWidth = 3;
          ctx.beginPath();
          ctx.roundRect(cx - 18, cy - 18, 36, 36, 6);
          ctx.fill();
          ctx.stroke();
        }
      }
    }

    // Boot Menu on Load
    window.onload = function () {
      renderDishMenu();
    };
  </script>
</body>
</html>
