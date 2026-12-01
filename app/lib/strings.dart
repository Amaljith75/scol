// Every word on the app's own buttons and labels, in English and Malayalam.
// (Lesson text is not here: it comes from the content/ folder.)
const Map<String, List<String>> _s = {
  'hi': ['Hi', 'ഹായ്'],
  'go': ["Let's go!", 'തുടങ്ങാം!'],
  'next': ['Next', 'അടുത്തത്'],
  'start': ['START', 'തുടങ്ങൂ'],
  'hint': ['Hint', 'സൂചന'],
  'check': ['Check', 'നോക്കാം'],
  'showAnswer': ['Show answer', 'ഉത്തരം കാണിക്കൂ'],
  'gotIt': ['I got it', 'എനിക്ക് കിട്ടി'],
  'notYet': ['Not yet', 'ഇനിയും വേണം'],
  'continue': ['Continue', 'തുടരൂ'],
  'done': ['Done', 'കഴിഞ്ഞു'],
  'back': ['Back', 'പിന്നോട്ട്'],
  'subjects': ['My subjects', 'എന്റെ വിഷയങ്ങൾ'],
  'todayGoal': ["Today's goal", 'ഇന്നത്തെ ലക്ഷ്യം'],
  'lessons': ['lessons', 'പാഠങ്ങൾ'],
  'comingSoon': ['Lessons are on the way!', 'പാഠങ്ങൾ ഉടൻ വരും!'],
  'practice': ['Practice time', 'പരിശീലന സമയം'],
  'nextUp': ['Next for you', 'അടുത്തത്'],
  'allDone': ['You finished everything here. Amazing!', 'ഇവിടെയുള്ളതെല്ലാം നീ പൂർത്തിയാക്കി. അടിപൊളി!'],
  'timeUp': [
    'That is enough learning for today. See you tomorrow!',
    'ഇന്നത്തേക്ക് ഇത്രയും മതി. നാളെ കാണാം!'
  ],
  'lessonDone': ['Level complete!', 'ലെവൽ പൂർത്തിയായി!'],
  'level': ['Level', 'ലെവൽ'],
  'stars': ['stars', 'നക്ഷത്രങ്ങൾ'],
  'dayStreak': ['day streak', 'ദിവസം തുടർച്ചയായി'],
  'parents': ['Parents', 'രക്ഷിതാക്കൾ'],
  'rewards': ['Rewards', 'സമ്മാനങ്ങൾ'],
  'answerIs': ['The answer is', 'ഉത്തരം'],
  'lookAgain': ['Look at it once more, slowly.', 'പതുക്കെ ഒന്നുകൂടി നോക്കൂ.'],
  'tryLater': ['We will try this one again in a little while.', 'ഇത് നമുക്ക് കുറച്ചു കഴിഞ്ഞ് ഒന്നുകൂടി നോക്കാം.'],
  'again': ['Remember this one? Let us try again.', 'ഇത് ഓർമ്മയുണ്ടോ? ഒന്നുകൂടി നോക്കാം.'],
  'think': ['Think about it, then tap Show answer.', "ആലോചിച്ചിട്ട് 'ഉത്തരം കാണിക്കൂ' അമർത്തൂ."],
  'example': ['Example', 'ഉദാഹരണം'],
  'story': ['A little story', 'ഒരു കൊച്ചു കഥ'],
  'picture': ['Look at it this way', 'ഇങ്ങനെ നോക്കൂ'],
  'home': ['Home', 'ഹോം'],
  'account': ['Account', 'അക്കൗണ്ട്'],
  'dragSticks': ['Drag a stick onto a shape', 'ഒരു ഈർക്കിൽ രൂപത്തിലേക്ക് വലിച്ചിടൂ'],
  'moveBeads': ['Tap or drag on a rod to move beads', 'മണികൾ നീക്കാൻ കമ്പിയിൽ തൊടുകയോ വലിക്കുകയോ ചെയ്യൂ'],
  'askTitle': ['Ask a question', 'ഒരു ചോദ്യം ചോദിക്കൂ'],
  'askOff': [
    'Ask a grown-up to turn on "Ask questions" in the Parents section first.',
    'ആദ്യം രക്ഷിതാക്കളുടെ ഭാഗത്ത് "ചോദ്യങ്ങൾ ചോദിക്കാം" ഓണാക്കാൻ മുതിർന്നവരോട് പറയൂ.'
  ],
  'askPrompt': ['Ask {name} anything about this lesson!', 'ഈ പാഠത്തെക്കുറിച്ച് {name}-നോട് എന്തും ചോദിക്കൂ!'],
  'askListening': ['I am listening...', 'ഞാൻ കേൾക്കുന്നു...'],
  'askThinking': ['Let me think...', 'ഞാൻ ആലോചിക്കട്ടെ...'],
  'askType': ['Or type your question', 'അല്ലെങ്കിൽ ചോദ്യം ടൈപ്പ് ചെയ്യൂ'],
  'askNoMic': [
    'Speaking is not available on this phone. You can type instead.',
    'ഈ ഫോണിൽ സംസാരിച്ച് ചോദിക്കാൻ പറ്റില്ല. ടൈപ്പ് ചെയ്യാം.'
  ],
  'ask': ['Ask', 'ചോദിക്കൂ'],
  'endTalk': ['End', 'നിർത്തൂ'],
  'live': ['Live', 'ലൈവ്'],
  'liveLessonFailed': ['Live tutor could not start. Check the internet and try again.', 'ലൈവ് ടീച്ചറെ വിളിക്കാൻ പറ്റിയില്ല. ഇന്റർനെറ്റ് നോക്കി വീണ്ടും ശ്രമിക്കൂ.'],
  'liveConnecting': ['Calling your tutor...', 'നിന്റെ ടീച്ചറെ വിളിക്കുന്നു...'],
  'liveTalking': ['{name} is talking', '{name} സംസാരിക്കുന്നു'],
  'liveEnded': ['Talk ended. You can type a question.', 'സംസാരം കഴിഞ്ഞു. ചോദ്യം ടൈപ്പ് ചെയ്യാം.'],
  'listenTutor': ['Listen', 'കേൾക്കൂ'],
  'myProgress': ['How am I doing?', 'ഞാൻ എങ്ങനെയുണ്ട്?'],
  'explainMore': ['Explain more', 'വിശദമാക്കൂ'],
  'newLessons': ['New lessons have arrived!', 'പുതിയ പാഠങ്ങൾ എത്തി!'],
  'slideScale': ['Drag the scale left or right', 'സ്കെയിൽ ഇടത്തോട്ടോ വലത്തോട്ടോ വലിക്കൂ'],
  'locked': ['Finish the lesson before this one first.', 'ഇതിന് മുമ്പുള്ള പാഠം ആദ്യം പൂർത്തിയാക്കൂ.'],
};

String tr(String key, String lang) {
  final v = _s[key];
  if (v == null) return key;
  return lang == 'ml' ? v[1] : v[0];
}
