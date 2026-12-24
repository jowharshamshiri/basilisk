# basilisk

Base64 for Rattle programs: bytes to text and back (RFC 4648), whole or in pieces, and the forgiving decoding
that web standards use, proved correct.

```rattle
/// The value of an HTTP Basic "Authorization" header.
fn basic(user: &str, password: &str) -> String {
    let mut value = String::from("Basic ");
    basilisk::STANDARD.encode_into(format!("{user}:{password}").as_bytes(), &mut value);
    value
}
```

`basic("Aladdin", "open sesame")` is `Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==`. A whole program that does this, with
its result proved, is in the repository's `examples/basic_auth`.

The can is not in a registry yet. Until it is, take it from this repository, as `examples/basic_auth` does with
Bazel's `local_path_override`.

## Interface

```rattle
pub struct Encoding { /* private */ }

pub const STANDARD: Encoding;            // + and /, padded
pub const STANDARD_NO_PAD: Encoding;     // + and /
pub const URL_SAFE: Encoding;            // - and _, padded
pub const URL_SAFE_NO_PAD: Encoding;     // - and _

impl Encoding {
    pub fn encode(self, bytes: &[u8]) -> String;
    pub fn encode_into(self, bytes: &[u8], text: &mut String);
    pub fn decode(self, text: &[u8]) -> Result<Vec<u8>, Base64Error>;
}

pub fn decode_forgiving(text: &[u8]) -> Result<Vec<u8>, Base64Error>;

pub struct Encoder { /* private */ }

impl Encoder {
    pub fn new(encoding: Encoding) -> Encoder;
    pub fn push(&mut self, bytes: &[u8], text: &mut String);
    pub fn finish(self, text: &mut String);
}

pub struct Decoder { /* private */ }

impl Decoder {
    pub fn new(encoding: Encoding) -> Decoder;
    pub fn push(&mut self, text: &[u8], bytes: &mut Vec<u8>) -> Result<(), Base64Error>;
    pub fn finish(self, bytes: &mut Vec<u8>) -> Result<(), Base64Error>;
}

pub enum Base64Error {
    InvalidByte { at: usize },
    InvalidLength,
    InvalidPadding,
    TrailingBits,
}
```

## What each does

- `encode` returns the text of `bytes`, and `encode_into` appends it to a text that you have.
- `decode` returns the bytes of a text, and accepts only the text that `encode` writes for them: padding is
  there exactly if the encoding has it, no whitespace, and no unused bit set.
- `decode_forgiving` reads the standard alphabet by the WHATWG Infra Standard's "forgiving-base64 decode",
  which `data:` URLs and `atob` use: it skips ASCII whitespace, takes padding or none, and drops unused bits.
- `Encoder` and `Decoder` take the input in pieces, split anywhere. `push` appends what is complete, and
  `finish` the rest.

An error gives no partial result. A `Decoder`'s `push` that fails leaves `bytes` as it was before that call, and
every later call gives the same error; what earlier pieces appended stays, and is yours to discard.

| Error | When |
|---|---|
| `InvalidByte { at }` | The byte at `at` is not in the alphabet, or is a `=` where no padding can be, or follows the padding. `at` counts from 0, and in a `Decoder` from its first piece. |
| `InvalidLength` | The text ends after the first character of a group, too few for a byte. |
| `InvalidPadding` | Padding is missing or incomplete, or there although the encoding has none. |
| `TrailingBits` | The last character has bits set that no byte uses. |

Errors print as a sentence and never repeat the input.

## Limits

None on length. The time is linear. Encoded text is a third longer than the bytes, and decoded bytes are fewer
than the text's; nothing else is allocated. An `Encoder` holds at most two bytes between pieces, and a `Decoder`
three characters.

## What is proved

`rack build` checks these claims, with toolchain 0.3.58. `specs/Base64.antt` is the model: short definitions, written to
be compared with the text of the two standards.

| | Claim |
|---|---|
| `encode`, `encode_into` | **Correct.** The text is the one that the model gives, in each of the four encodings. |
| `decode` | **Correct.** An `Ok` holds the bytes that the model gives for the text, and an `Err` means that it gives none. |
| `decode_forgiving` | **Correct**, in the same sense, by the steps of the Infra Standard. |
| `Encoder`, `Decoder` | **Correct.** Pieces, split anywhere, give what the model gives for the whole. |
| Printing an error | **In bounds.** |
| All of them | They do nothing beside giving their results but **allocate** (`specs/Allows.antt`): no file, clock or device. A crate that proves such a limit of itself can call them. |

Everything but printing an error is also **total**: it ends and never panics, for every input. That does not cover
running out of memory or stack.

`lemmas/` proves what follows from the model, for your own proofs to use:

- `Roundtrip.antt`: decoding what `encode` wrote gives the bytes back (`decoded-encoded`), and encoding what
  `decode` accepted gives the same text back (`encoded-decoded`). So each value has one spelling.
- `Pieces.antt`: two pushes are one push of both pieces (`encodes-both`, `decodes-both`), and from `new` to
  `finish` they give what the whole gives (`encodes-whole`, `decodes-whole`, `refuses-piece`, `refuses-end`).
- `Forgiving.antt`: reading in one pass gives what the standard's steps give.

A contract cannot name a constant that is a struct, so `specs/Base64.antt` defines the four encodings again,
under the names of the constants.

**Only tested:** which error is reported, its position and its message. The tests in `src/tests.rt` cover
RFC 4648's examples (sections 9 and 10) and both alphabets, every error, and every way to cut a text in three. The
repository's `conformance/` runs `decode_forgiving` on the 80 cases of web-platform-tests' `base64.json`, at
commit `6b199f22`, and all pass.

Rattle is experimental research software: a proof is checked by that toolchain, under the assumptions that the
toolchain's proof report states. A program built with proofs off has only the tests.

## Standards

RFC 4648, sections 4 and 5. `decode` rejects what section 3 lets a decoder reject: line breaks, other
characters, missing padding and unused bits that are set. `decode_forgiving` follows the Infra Standard, and
differs from it in nothing but that it takes bytes: any that is not ASCII is an error, as the character would be.

## What it does not do

- **It is not constant-time.** Its time and its branches depend on the data, so decoding a key can leak it to
  someone who measures. Do not use it for secrets where that matters.
- It writes no line breaks, as MIME and PEM have. Insert them as you write the text, and remove them before
  `decode`; `decode_forgiving` skips them.
- It has no custom alphabets.
- It reads no file and no socket: read yourself, and `push` what you read.

## Licence

Apache-2.0. The repository's `conformance/` holds test data of web-platform-tests under BSD-3-Clause, which is
no part of this can.
