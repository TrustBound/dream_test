import dream_test/gherkin/step_trie.{
  type StepMatch, type StepTrie, AnyParam, CapturedFloat, CapturedInt,
  CapturedString, CapturedWord, FloatParam, IntParam, LiteralText, StepMatch,
  StringParam, WordParam, insert, lookup, new, parse_step_pattern,
  tokenize_step_text,
}
import dream_test/gherkin/types.{GivenPhase, ThenPhase, WhenPhase}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/unit.{describe, it}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result.{replace_error, try}
import gleam/string.{drop_end, repeat}

pub fn tests() {
  describe("dream_test/gherkin/step_trie", [
    it(
      "parse_step_pattern splits prefix/suffix placeholders (${float}USD)",
      fn() {
        parse_step_pattern("${float}USD")
        |> should
        |> be_equal([
          [
            LiteralText("$"),
            FloatParam,
            LiteralText("USD"),
          ],
        ])
        |> or_fail_with("pattern ${float}USD should split into $, float, USD")
      },
    ),

    it("parse_step_pattern splits suffix placeholders ({int}%)", fn() {
      parse_step_pattern("{int}%")
      |> should
      |> be_equal([[IntParam, LiteralText("%")]])
      |> or_fail_with("pattern {int}% should split into int, %")
    }),

    it("parse_step_pattern gives one list of segments for each word", fn() {
      parse_step_pattern("I add {string} {word} {}")
      |> should
      |> be_equal([
        [LiteralText("I")],
        [LiteralText("add")],
        [StringParam],
        [WordParam],
        [AnyParam],
      ])
      |> or_fail_with("each word should have its own segments")
    }),

    it("parse_step_pattern keeps other text in braces as literal text", fn() {
      parse_step_pattern("a{name}{int}")
      |> should
      |> be_equal([[LiteralText("a{name}"), IntParam]])
      |> or_fail_with("{name} is not a placeholder")
    }),

    it("tokenize_step_text preserves quoted strings as a single token", fn() {
      tokenize_step_text("I add \"Red Widget\" to cart")
      |> should
      |> be_equal(["I", "add", "\"Red Widget\"", "to", "cart"])
      |> or_fail_with("quoted strings should be one token")
    }),

    it("tokenize_step_text keeps a quote inside a word as a character", fn() {
      [
        tokenize_step_text("the input 5\" is valid"),
        tokenize_step_text("O\"Brien says \"hi there\""),
        tokenize_step_text("a \"quoted\"run ends\" here"),
      ]
      |> should
      |> be_equal([
        ["the", "input", "5\"", "is", "valid"],
        ["O\"Brien", "says", "\"hi there\""],
        ["a", "\"quoted\"run ends\"", "here"],
      ])
      |> or_fail_with(
        "a quoted run starts at the start of a word and ends before a space",
      )
    }),

    it("tokenize_step_text ends a quoted run before punctuation", fn() {
      [
        tokenize_step_text("I add \"apple\", \"banana\""),
        tokenize_step_text("call (\"hello world\")"),
        tokenize_step_text("the page is \"Home\"."),
        tokenize_step_text("pick \"a\" \"b\""),
        tokenize_step_text("the name is \"\" now"),
        tokenize_step_text("ask \"why\"? \"how\"! \"so\"; \"then\":"),
      ]
      |> should
      |> be_equal([
        ["I", "add", "\"apple\",", "\"banana\""],
        ["call", "(\"hello world\")"],
        ["the", "page", "is", "\"Home\"."],
        ["pick", "\"a\"", "\"b\""],
        ["the", "name", "is", "\"\"", "now"],
        ["ask", "\"why\"?", "\"how\"!", "\"so\";", "\"then\":"],
      ])
      |> or_fail_with(
        "a quoted run ends at a quote before a space, the end, or punctuation",
      )
    }),

    it("lookup matches a quoted payload of 20000 characters", fn() {
      let payload = repeat("ab cd ", 3334) |> drop_end(4)
      new()
      |> insert(GivenPhase, "I send {string}", "send")
      |> result.map(lookup(_, GivenPhase, "I send \"" <> payload <> "\""))
      |> should
      |> be_equal(
        Ok(
          Some(
            StepMatch(handler: "send", captures: [
              CapturedString(payload),
            ]),
          ),
        ),
      )
      |> or_fail_with("expected the whole payload as one captured string")
    }),

    it("lookup matches quoted values next to punctuation", fn() {
      new()
      |> insert(GivenPhase, "I add {string}, {string}", "add")
      |> try(insert(_, GivenPhase, "call ({string})", "call"))
      |> try(insert(_, GivenPhase, "the page is {string}.", "page"))
      |> result.map(lookup_quotes_before_punctuation)
      |> should
      |> be_equal(
        Ok([
          Some(
            StepMatch(handler: "add", captures: [
              CapturedString("apple"),
              CapturedString("banana"),
            ]),
          ),
          Some(
            StepMatch(handler: "call", captures: [
              CapturedString("hello world"),
            ]),
          ),
          Some(
            StepMatch(handler: "page", captures: [
              CapturedString("Home"),
            ]),
          ),
        ]),
      )
      |> or_fail_with("a quoted value next to punctuation should match")
    }),

    it("lookup matches step text with a quote inside a word", fn() {
      new()
      |> insert(GivenPhase, "the input {word} is valid", "valid")
      |> try(insert(_, GivenPhase, "{word} says {string}", "says"))
      |> result.map(lookup_quotes_in_words)
      |> should
      |> be_equal(
        Ok([
          Some(
            StepMatch(handler: "valid", captures: [
              CapturedWord("5\""),
            ]),
          ),
          Some(
            StepMatch(handler: "says", captures: [
              CapturedWord("O\"Brien"),
              CapturedString("hi"),
            ]),
          ),
        ]),
      )
      |> or_fail_with("a quote inside a word should not join the next words")
    }),

    it("tokenize_step_text does not split a word at digits", fn() {
      tokenize_step_text("price is $99.99USD for user42")
      |> should
      |> be_equal(["price", "is", "$99.99USD", "for", "user42"])
      |> or_fail_with("only spaces should split words")
    }),

    it("lookup captures an int value for {int}", fn() {
      new()
      |> insert(GivenPhase, "I have {int} items", "handler")
      |> result.map(lookup(_, GivenPhase, "I have 42 items"))
      |> should
      |> be_equal(Ok(Some(StepMatch("handler", [CapturedInt(42)]))))
      |> or_fail_with("expected int step match with CapturedInt(42)")
    }),

    it("lookup captures a float value for ${float}", fn() {
      new()
      |> insert(ThenPhase, "the total is ${float}", "money")
      |> result.map(lookup(_, ThenPhase, "the total is $19.99"))
      |> should
      |> be_equal(Ok(Some(StepMatch("money", [CapturedFloat(19.99)]))))
      |> or_fail_with("expected float step match with CapturedFloat(19.99)")
    }),

    it("lookup matches {word} against a word that holds digits", fn() {
      new()
      |> insert(GivenPhase, "the user is {word}", "user")
      |> result.map(lookup(_, GivenPhase, "the user is user42"))
      |> should
      |> be_equal(Ok(Some(StepMatch("user", [CapturedWord("user42")]))))
      |> or_fail_with("{word} should capture user42")
    }),

    it("lookup matches a literal pattern that mixes digits and letters", fn() {
      new()
      |> insert(GivenPhase, "I enable 2FA", "two_factor")
      |> result.map(lookup(_, GivenPhase, "I enable 2FA"))
      |> should
      |> be_equal(Ok(Some(StepMatch("two_factor", []))))
      |> or_fail_with("a literal pattern should match its own text")
    }),

    it("lookup matches a literal pattern that holds a quoted run", fn() {
      new()
      |> insert(WhenPhase, "I click \"Save changes\"", "save")
      |> result.map(lookup(_, WhenPhase, "I click \"Save changes\""))
      |> should
      |> be_equal(Ok(Some(StepMatch("save", []))))
      |> or_fail_with("a literal pattern should match its own text")
    }),

    it("lookup tries a placeholder when a literal branch does not match", fn() {
      new()
      |> insert(GivenPhase, "I have {int} items", "count")
      |> try(insert(_, GivenPhase, "I have 5 apples", "apples"))
      |> result.map(lookup(_, GivenPhase, "I have 5 items"))
      |> should
      |> be_equal(Ok(Some(StepMatch("count", [CapturedInt(5)]))))
      |> or_fail_with("the {int} pattern should match after the literal fails")
    }),

    it("lookup tries {} when a {word} branch does not match", fn() {
      new()
      |> insert(GivenPhase, "I see {word} here", "word")
      |> try(insert(_, GivenPhase, "I see {} there", "any"))
      |> result.map(lookup(_, GivenPhase, "I see thing there"))
      |> should
      |> be_equal(Ok(Some(StepMatch("any", [CapturedWord("thing")]))))
      |> or_fail_with("the {} pattern should match after {word} fails")
    }),

    it(
      "lookup tries a placeholder when the literal branch has no handler for the phase",
      fn() {
        new()
        |> insert(GivenPhase, "a b", "literal")
        |> try(insert(_, ThenPhase, "a {word}", "word"))
        |> result.map(lookup(_, ThenPhase, "a b"))
        |> should
        |> be_equal(Ok(Some(StepMatch("word", [CapturedWord("b")]))))
        |> or_fail_with("the Then pattern should match")
      },
    ),

    it("lookup prefers a literal word to a placeholder when both match", fn() {
      new()
      |> insert(GivenPhase, "I have {int} items", "count")
      |> try(insert(_, GivenPhase, "I have 5 items", "five"))
      |> result.map(lookup(_, GivenPhase, "I have 5 items"))
      |> should
      |> be_equal(Ok(Some(StepMatch("five", []))))
      |> or_fail_with("the literal pattern should win")
    }),

    it("lookup prefers {int} to {word} when both match", fn() {
      new()
      |> insert(GivenPhase, "I have {word} items", "word")
      |> try(insert(_, GivenPhase, "I have {int} items", "count"))
      |> result.map(lookup(_, GivenPhase, "I have 5 items"))
      |> should
      |> be_equal(Ok(Some(StepMatch("count", [CapturedInt(5)]))))
      |> or_fail_with("the {int} pattern should win")
    }),

    it("lookup returns None for unmatched steps", fn() {
      let trie = new()
      lookup(trie, GivenPhase, "I have 1 item")
      |> should
      |> be_equal(None)
      |> or_fail_with("empty trie should not match")
    }),

    it("lookup captures any word for a {} placeholder", fn() {
      new()
      |> insert(GivenPhase, "I see {} here", "h")
      |> result.map(lookup(_, GivenPhase, "I see thing here"))
      |> should
      |> be_equal(Ok(Some(StepMatch("h", [CapturedWord("thing")]))))
      |> or_fail_with("{} should capture the word")
    }),

    it("lookup finds the second of two patterns with a shared prefix", fn() {
      new()
      |> insert(GivenPhase, "a b", "h1")
      |> try(insert(_, GivenPhase, "a c", "h2"))
      |> result.map(lookup(_, GivenPhase, "a c"))
      |> should
      |> be_equal(Ok(Some(StepMatch("h2", []))))
      |> or_fail_with("the second pattern should match")
    }),

    it("lookup returns None for text that is only a pattern prefix", fn() {
      new()
      |> insert(GivenPhase, "a b", "h")
      |> result.map(lookup(_, GivenPhase, "a"))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("a prefix has no handler")
    }),

    it("lookup does not match a handler of another phase", fn() {
      new()
      |> insert(GivenPhase, "a b", "h")
      |> result.map(lookup(_, WhenPhase, "a b"))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("a Given handler should not match a When step")
    }),

    it("lookup finds the handler of the phase it is given", fn() {
      new()
      |> insert(GivenPhase, "a b", "given")
      |> try(insert(_, ThenPhase, "a b", "then"))
      |> result.map(lookup(_, ThenPhase, "a b"))
      |> should
      |> be_equal(Ok(Some(StepMatch("then", []))))
      |> or_fail_with("the Then handler should match a Then step")
    }),

    it("insert rejects a pattern defined twice in one phase", fn() {
      new()
      |> insert(WhenPhase, "I add {int} items", "first")
      |> try(insert(_, WhenPhase, "I add {int} items", "second"))
      |> should
      |> be_equal(Error(
        "Duplicate step definition: When \"I add {int} items\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("a second definition in one phase should be an error")
    }),

    it("insert rejects a {float} placeholder defined twice in one phase", fn() {
      new()
      |> insert(ThenPhase, "{float}", "first")
      |> try(insert(_, ThenPhase, "{float}", "second"))
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Then \"{float}\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("a second definition in one phase should be an error")
    }),

    it("insert rejects a {string} placeholder defined twice in one phase", fn() {
      new()
      |> insert(ThenPhase, "{string}", "first")
      |> try(insert(_, ThenPhase, "{string}", "second"))
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Then \"{string}\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("a second definition in one phase should be an error")
    }),

    it("insert rejects a {word} placeholder defined twice in one phase", fn() {
      new()
      |> insert(ThenPhase, "{word}", "first")
      |> try(insert(_, ThenPhase, "{word}", "second"))
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Then \"{word}\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("a second definition in one phase should be an error")
    }),

    it("insert rejects a {} placeholder defined twice in one phase", fn() {
      new()
      |> insert(ThenPhase, "{}", "first")
      |> try(insert(_, ThenPhase, "{}", "second"))
      |> should
      |> be_equal(Error(
        "Duplicate step definition: Then \"{}\" is already defined. Each pattern can have one definition for each of Given, When and Then.",
      ))
      |> or_fail_with("a second definition in one phase should be an error")
    }),

    it("tokenize_step_text ignores repeated spaces", fn() {
      tokenize_step_text("a  b")
      |> should
      |> be_equal(["a", "b"])
      |> or_fail_with("two spaces should not make an empty token")
    }),

    it("lookup captures a negative int between literal text", fn() {
      new()
      |> insert(GivenPhase, "the range is a{int}b", "h")
      |> result.map(lookup(_, GivenPhase, "the range is a-5b"))
      |> should
      |> be_equal(Ok(Some(StepMatch("h", [CapturedInt(-5)]))))
      |> or_fail_with("{int} should capture -5")
    }),

    it("lookup captures an int before a suffix", fn() {
      new()
      |> insert(GivenPhase, "the rate is {int}%", "h")
      |> result.map(lookup(_, GivenPhase, "the rate is 10%"))
      |> should
      |> be_equal(Ok(Some(StepMatch("h", [CapturedInt(10)]))))
      |> or_fail_with("{int}% should capture 10")
    }),

    it("lookup needs a space in the text where the pattern has one", fn() {
      new()
      |> insert(GivenPhase, "the price is $ {float}", "h")
      |> result.map(lookup(_, GivenPhase, "the price is $19.99"))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("$ {float} should not match $19.99")
    }),

    it("lookup does not match {float} against a number with two points", fn() {
      new()
      |> insert(GivenPhase, "version {float}", "h")
      |> result.map(lookup(_, GivenPhase, "version 1.2.3"))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("1.2.3 is not a float")
    }),

    it("lookup does not match {float} against a number with a comma", fn() {
      new()
      |> insert(GivenPhase, "total {float}", "h")
      |> result.map(lookup_comma_numbers)
      |> should
      |> be_equal(Ok([None, None]))
      |> or_fail_with("1,000 and 1,5 are not floats")
    }),

    it("lookup does not match {int} against a number with a comma", fn() {
      new()
      |> insert(GivenPhase, "total {int}", "h")
      |> result.map(lookup(_, GivenPhase, "total 1,000"))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("1,000 is not an int")
    }),

    it("lookup captures a quoted string without its quotes", fn() {
      new()
      |> insert(GivenPhase, "the message is {string}", "h")
      |> result.map(lookup(_, GivenPhase, "the message is \"hello world\""))
      |> should
      |> be_equal(Ok(Some(StepMatch("h", [CapturedString("hello world")]))))
      |> or_fail_with("{string} should capture hello world")
    }),

    it("lookup captures an empty quoted string", fn() {
      new()
      |> insert(GivenPhase, "the message is {string}", "h")
      |> result.map(lookup(_, GivenPhase, "the message is \"\""))
      |> should
      |> be_equal(Ok(Some(StepMatch("h", [CapturedString("")]))))
      |> or_fail_with("{string} should capture an empty string")
    }),

    it("lookup does not match {string} against text with a quote inside", fn() {
      new()
      |> insert(GivenPhase, "the message is {string}", "h")
      |> result.map(lookup(_, GivenPhase, "the message is \"a\"b\""))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("a string has no quote inside")
    }),

    it("lookup does not match {string} against one quote", fn() {
      new()
      |> insert(GivenPhase, "the message is {string}", "h")
      |> result.map(lookup(_, GivenPhase, "the message is \""))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("one quote is not a string")
    }),

    it("lookup does not match {string} against unquoted text", fn() {
      new()
      |> insert(GivenPhase, "the message is {string}", "h")
      |> result.map(lookup(_, GivenPhase, "the message is hello"))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("hello is not a string")
    }),

    it("lookup does not match {word} against a quoted run with a space", fn() {
      new()
      |> insert(WhenPhase, "I click {word}", "h")
      |> result.map(lookup(_, WhenPhase, "I click \"Save changes\""))
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("{word} has no space")
    }),

    it("lookup matches {} against a quoted run with a space", fn() {
      new()
      |> insert(WhenPhase, "I click {}", "h")
      |> result.map(lookup(_, WhenPhase, "I click \"Save changes\""))
      |> should
      |> be_equal(
        Ok(
          Some(
            StepMatch("h", [
              CapturedWord("\"Save changes\""),
            ]),
          ),
        ),
      )
      |> or_fail_with("{} should capture the whole word")
    }),

    it("lookup gives a placeholder the longest text that still matches", fn() {
      new()
      |> insert(GivenPhase, "the path is {word}-{word}", "h")
      |> result.map(lookup(_, GivenPhase, "the path is a-b-c"))
      |> should
      |> be_equal(
        Ok(
          Some(
            StepMatch("h", [
              CapturedWord("a-b"),
              CapturedWord("c"),
            ]),
          ),
        ),
      )
      |> or_fail_with("the first {word} should take a-b")
    }),

    it("lookup prefers a word with more segments", fn() {
      new()
      |> insert(GivenPhase, "the rate is {word}", "word")
      |> try(insert(_, GivenPhase, "the rate is {int}%", "percent"))
      |> result.map(lookup(_, GivenPhase, "the rate is 10%"))
      |> should
      |> be_equal(Ok(Some(StepMatch("percent", [CapturedInt(10)]))))
      |> or_fail_with("{int}% should win over {word}")
    }),

    it("lookup prefers literal text to a placeholder in the same place", fn() {
      new()
      |> insert(GivenPhase, "the code is {word}x", "word")
      |> try(insert(_, GivenPhase, "the code is a{word}", "a"))
      |> result.map(lookup(_, GivenPhase, "the code is abx"))
      |> should
      |> be_equal(Ok(Some(StepMatch("a", [CapturedWord("bx")]))))
      |> or_fail_with("a{word} should win over {word}x")
    }),

    it("lookup prefers longer literal text in the same place", fn() {
      new()
      |> insert(GivenPhase, "the code is a{word}", "a")
      |> try(insert(_, GivenPhase, "the code is ab{word}", "ab"))
      |> try(insert(_, GivenPhase, "the code is ac{word}", "ac"))
      |> result.map(lookup(_, GivenPhase, "the code is abc"))
      |> should
      |> be_equal(Ok(Some(StepMatch("ab", [CapturedWord("c")]))))
      |> or_fail_with("ab{word} should win over a{word}")
    }),

    it("lookup prefers {string} to {}", fn() {
      new()
      |> insert(GivenPhase, "I see {}", "any")
      |> try(insert(_, GivenPhase, "I see {float}", "float"))
      |> try(insert(_, GivenPhase, "I see {string}", "string"))
      |> result.map(lookup(_, GivenPhase, "I see \"x\""))
      |> should
      |> be_equal(Ok(Some(StepMatch("string", [CapturedString("x")]))))
      |> or_fail_with("{string} should win over {}")
    }),

    it("lookup matches {float} against Cucumber numbers", fn() {
      ["20", ".5", "-3", "+2", "007", "1e5", "1E5", "1.5e-3", "-2.5E+2", "4.68"]
      |> list.map(float_capture)
      |> should
      |> be_equal([
        Ok(Some(20.0)),
        Ok(Some(0.5)),
        Ok(Some(-3.0)),
        Ok(Some(2.0)),
        Ok(Some(7.0)),
        Ok(Some(100_000.0)),
        Ok(Some(100_000.0)),
        Ok(Some(0.0015)),
        Ok(Some(-250.0)),
        Ok(Some(4.68)),
      ])
      |> or_fail_with("each text should be a float")
    }),

    it("lookup does not match {float} against text that is not a number", fn() {
      [
        "5.",
        ".",
        "-",
        "e5",
        "1,000",
        "NaN",
        "Infinity",
        "1e",
        "1e+",
        "--1",
        "1e5x",
      ]
      |> list.map(float_capture)
      |> should
      |> be_equal([
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
        Ok(None),
      ])
      |> or_fail_with("no text should be a float")
    }),

    it("lookup matches {float} with text around it", fn() {
      new()
      |> insert(GivenPhase, "pay ${float}USD", "usd")
      |> try(insert(_, GivenPhase, "rate {float}%", "rate"))
      |> try(insert(_, GivenPhase, "it costs {float}.", "cost"))
      |> result.map(lookup_floats_with_text)
      |> should
      |> be_equal(
        Ok([
          Some(StepMatch("usd", [CapturedFloat(20.0)])),
          Some(StepMatch("rate", [CapturedFloat(50.0)])),
          Some(StepMatch("cost", [CapturedFloat(20.0)])),
        ]),
      )
      |> or_fail_with("{float} should take a whole number before the text")
    }),

    it("lookup prefers {float} to {word} and {} for a whole number", fn() {
      new()
      |> insert(GivenPhase, "total {word}", "word")
      |> try(insert(_, GivenPhase, "total {}", "any"))
      |> try(insert(_, GivenPhase, "total {float}", "float"))
      |> result.map(lookup(_, GivenPhase, "total 20"))
      |> should
      |> be_equal(Ok(Some(StepMatch("float", [CapturedFloat(20.0)]))))
      |> or_fail_with("{float} should win over {word} and {}")
    }),

    it("lookup still prefers {int} to {float} for a whole number", fn() {
      new()
      |> insert(GivenPhase, "total {float}", "float")
      |> try(insert(_, GivenPhase, "total {int}", "int"))
      |> result.map(lookup(_, GivenPhase, "total 20"))
      |> should
      |> be_equal(Ok(Some(StepMatch("int", [CapturedInt(20)]))))
      |> or_fail_with("{int} should win over {float}")
    }),

    it("lookup prefers {float} to {}", fn() {
      new()
      |> insert(GivenPhase, "I see {}", "any")
      |> try(insert(_, GivenPhase, "I see {float}", "float"))
      |> result.map(lookup(_, GivenPhase, "I see 1.5"))
      |> should
      |> be_equal(Ok(Some(StepMatch("float", [CapturedFloat(1.5)]))))
      |> or_fail_with("{float} should win over {}")
    }),
  ])
}

fn lookup_comma_numbers(
  trie: StepTrie(String),
) -> List(Option(StepMatch(String))) {
  [
    lookup(trie, GivenPhase, "total 1,000"),
    lookup(trie, GivenPhase, "total 1,5"),
  ]
}

fn lookup_quotes_before_punctuation(
  trie: StepTrie(String),
) -> List(Option(StepMatch(String))) {
  [
    lookup(trie, GivenPhase, "I add \"apple\", \"banana\""),
    lookup(trie, GivenPhase, "call (\"hello world\")"),
    lookup(trie, GivenPhase, "the page is \"Home\"."),
  ]
}

fn lookup_quotes_in_words(
  trie: StepTrie(String),
) -> List(Option(StepMatch(String))) {
  [
    lookup(trie, GivenPhase, "the input 5\" is valid"),
    lookup(trie, GivenPhase, "O\"Brien says \"hi\""),
  ]
}

/// The float that `n {float}` captures from `n <text>`, or `None`.
fn float_capture(text: String) -> Result(Option(Float), Nil) {
  new()
  |> insert(GivenPhase, "n {float}", "n")
  |> replace_error(Nil)
  |> result.map(lookup(_, GivenPhase, "n " <> text))
  |> result.map(captured_float)
}

fn captured_float(found: Option(StepMatch(String))) -> Option(Float) {
  case found {
    Some(StepMatch(_, [CapturedFloat(value)])) -> Some(value)
    _ -> None
  }
}

fn lookup_floats_with_text(
  trie: StepTrie(String),
) -> List(Option(StepMatch(String))) {
  [
    lookup(trie, GivenPhase, "pay $20USD"),
    lookup(trie, GivenPhase, "rate 50%"),
    lookup(trie, GivenPhase, "it costs 20."),
  ]
}
