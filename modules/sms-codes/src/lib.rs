//! Incoming SMS recognition is local and stateless. Message bodies are never
//! written to module storage, returned as results, or sent over the network.
use copypaste_module_sdk::{Module, ModuleEnvironment, ModuleInvocation, ModuleOutput};
use regex::Regex;
use std::collections::BTreeSet;

pub struct SmsCodes {
    detector: CodeDetector,
}
impl Module for SmsCodes {
    fn create(_: ModuleEnvironment) -> Result<Self, String> {
        Ok(Self {
            detector: CodeDetector::new()?,
        })
    }
    fn invoke(&mut self, invocation: ModuleInvocation) -> Result<ModuleOutput, String> {
        if invocation.command != "extract-code" {
            return Err("Unknown SMS command.".into());
        }
        let text = invocation
            .arguments
            .get("text")
            .and_then(|value| value.as_str())
            .ok_or("SMS text is required.")?;
        Ok(ModuleOutput::Text {
            text: self.detector.extract_code(text).unwrap_or_default(),
        })
    }
}
copypaste_module_sdk::export_module!(SmsCodes);

struct CodeDetector {
    context: Regex,
    promotion: Regex,
    candidate: Regex,
}

/// Chinese, Japanese and Korean put no space between a code and the words
/// around it.
fn unspaced(c: char) -> bool {
    matches!(c,
        '\u{1100}'..='\u{11FF}' | '\u{3040}'..='\u{30FF}' | '\u{3130}'..='\u{318F}'
        | '\u{3400}'..='\u{4DBF}' | '\u{4E00}'..='\u{9FFF}' | '\u{AC00}'..='\u{D7AF}'
        | '\u{F900}'..='\u{FAFF}' | '\u{FF66}'..='\u{FF9F}')
}

/// Year, month, day and currency marks after a number in those scripts.
const UNITS: [char; 9] = ['年', '月', '日', '元', '円', '원', '년', '월', '일'];
/// A card or account ending, such as "尾号1234".
const ACCOUNT_ENDINGS: [&str; 3] = ["尾号", "尾號", "末尾"];

impl CodeDetector {
    fn new() -> Result<Self, String> {
        Ok(Self {
            context: Regex::new(concat!(
                r"(?i)\b(?:otp|pin|code|passcode|password|verification|verify|authentication|authorization|confirmation",
                r"|код|пароль|підтвердження|подтверждения|código|codigo|kennwort|passwort|tan",
                r"|v[ée]rification|authentification|validation|mot de passe",
                r"|senha|verifica[çc][ãa]o|confirma[çc][ãa]o|autentica[çc][ãa]o",
                r"|codice|verifica|conferma|autenticazione",
                r"|kod\w*|hasł\w*|weryfikac\w*|potwierdz\w*|autoryzac\w*|jednorazow\w*",
                r"|şifre\w*|doğrulama\w*|onay\w*)\b",
                r"|認証|確認コード|確認番号|パスワード|パスコード|暗証番号",
                r"|인증|확인\s?번호|비밀\s?번호|보안\s?코드",
                r"|验证码|驗證碼|校验码|动态码|动态密码|确认码|安全码|认证码|認證碼|密码|密碼|口令",
            )).map_err(|_| "Invalid authentication pattern.")?,
            promotion: Regex::new(concat!(
                r"(?i)\b(?:promo\w*|coupon|discount|voucher|промокод|промо|знижк\w*|скидк\w*|купон|посилк\w*|посылк\w*|parcel|tracking|delivery|pickup|order",
                r"|r[ée]duction|colis|livraison|desconto|cupom|encomenda|entrega|sconto|pacco|spedizione|consegna",
                r"|rabat\w*|kupon\w*|zniżk\w*|paczk\w*|przesyłk\w*|dostaw\w*|indirim\w*|kargo\w*|teslimat\w*|kampanya\w*)\b",
                r"|クーポン|割引|配達|宅配|荷物|お届け|쿠폰|할인|택배|배송|광고|优惠|促销|快递|取件|包裹|驿站",
            )).map_err(|_| "Invalid unrelated code pattern.")?,
            candidate: Regex::new(r"[0-9]{3,4}[ -][0-9]{3,4}|[A-Za-z0-9]+").map_err(|_| "Invalid code candidate pattern.")?,
        })
    }

    /// Keep leading zeroes and case. Equally plausible distinct codes are skipped
    /// instead of silently selecting a number such as a price or expiry date.
    fn extract_code(&self, text: &str) -> Option<String> {
        if text.is_empty() || text.len() > 64 * 1024 {
            return None;
        }
        let contexts: Vec<_> = self.context.find_iter(text).collect();
        if contexts.is_empty() {
            return None;
        }
        let promotions: Vec<_> = self.promotion.find_iter(text).collect();
        if !promotions.is_empty() {
            return None;
        }
        let mut best = BTreeSet::new();
        for candidate in self.candidate.find_iter(text) {
            let raw = candidate.as_str();
            if text[..candidate.start()]
                .chars()
                .next_back()
                .is_some_and(|c| (c.is_alphanumeric() && !unspaced(c)) || "/@.:".contains(c))
                || text[candidate.end()..]
                    .chars()
                    .next()
                    .is_some_and(|c| (c.is_alphanumeric() && !unspaced(c)) || "/@:".contains(c))
            {
                continue;
            }
            let code: String = raw.chars().filter(|c| c.is_ascii_alphanumeric()).collect();
            if !(4..=10).contains(&code.len())
                || (!code.bytes().any(|c| c.is_ascii_digit())
                    && !code.bytes().all(|c| c.is_ascii_uppercase()))
                || contexts.iter().any(|context| {
                    context.start() < candidate.end() && context.end() > candidate.start()
                })
            {
                continue;
            }
            // Phone numbers, account endings, dates, amounts and decimals aren't codes.
            if text[..candidate.start()].ends_with('+')
                || ACCOUNT_ENDINGS
                    .iter()
                    .any(|ending| text[..candidate.start()].ends_with(ending))
                || text[candidate.end()..].starts_with(['-', '/'])
                || text[candidate.end()..].starts_with(UNITS)
                || text[candidate.end()..].starts_with('.')
                    && text[candidate.end() + 1..]
                        .chars()
                        .next()
                        .is_some_and(|c| c.is_ascii_digit())
            {
                continue;
            }
            let distance = |start: usize, end: usize| {
                if end <= candidate.start() {
                    candidate.start() - end
                } else if start >= candidate.end() {
                    start - candidate.end()
                } else {
                    usize::MAX
                }
            };
            let score = contexts
                .iter()
                .map(|context| distance(context.start(), context.end()))
                .min()?;
            if score > 64 {
                continue;
            }
            best.insert(code);
        }
        (best.len() == 1).then(|| best.into_iter().next()).flatten()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use copypaste_module_sdk::serde_json;
    fn extract_code(text: &str) -> Option<String> {
        CodeDetector::new().unwrap().extract_code(text)
    }
    #[test]
    fn native_abi_returns_only_the_code_and_releases_owned_state() {
        // SAFETY: the exported static table is valid for this process. Inputs
        // remain borrowed through each call, calls are serialized, and every
        // native reply and the instance are released exactly once by their owner.
        unsafe {
            let api = &*copypaste_module_v1();
            let environment = br#"{"package_dir":"/module","data_dir":"/data"}"#;
            let instance = (api.create)(environment.as_ptr(), environment.len());
            assert!(!instance.is_null());
            for (sms, code) in [
                ("Ваш код підтвердження: 007123", "007123"),
                ("Your promo code is SAVE2026", ""),
            ] {
                let input = serde_json::to_vec(&serde_json::json!({"command":"extract-code", "arguments":{"text":sms}, "preferences":{}})).unwrap();
                let reply = (api.invoke)(instance, input.as_ptr(), input.len());
                let bytes =
                    std::slice::from_raw_parts(reply.buffer.data, reply.buffer.len).to_vec();
                (api.release)(reply.buffer);
                assert_eq!(reply.status, 0);
                assert_eq!(
                    serde_json::from_slice::<ModuleOutput>(&bytes).unwrap(),
                    ModuleOutput::Text { text: code.into() }
                );
            }
            (api.destroy)(instance);
        }
    }
    #[test]
    fn recognizes_login_confirmation_and_transaction_codes() {
        for (sms, code) in [
            (
                "Your verification code is 007123. Expires in 5 minutes.",
                "007123",
            ),
            (
                "Ваш код підтвердження: 123456. Не повідомляйте його нікому.",
                "123456",
            ),
            ("Код для підтвердження операції 9452", "9452"),
            ("OTP: aB12Cd", "aB12Cd"),
            ("OTP: ABCDEF", "ABCDEF"),
            ("PIN 9281", "9281"),
            ("Use 123456 to verify your account", "123456"),
            ("Your code: 123-456", "123456"),
            ("Your code: 123 456", "123456"),
            ("Your code: 654321\nFA+9qCX9VSu", "654321"),
            ("Mot de passe à usage unique : 482913", "482913"),
            ("Sua senha de acesso é 552901", "552901"),
            ("Il codice di verifica è 771204", "771204"),
            ("Twój kod weryfikacyjny: 330918", "330918"),
            ("Doğrulama kodunuz: 640217", "640217"),
        ] {
            assert_eq!(extract_code(sms).as_deref(), Some(code), "{sms}");
        }
    }
    #[test]
    fn reads_codes_written_next_to_chinese_japanese_and_korean_text() {
        for (sms, code) in [
            (
                "【银行】您尾号1234的卡正在支付，验证码：654321，请勿泄露。",
                "654321",
            ),
            ("验证码123456，有效期至2026年12月6日", "123456"),
            (
                "ご本人確認のため、認証番号987654を入力してください",
                "987654",
            ),
            ("[Web발신] 인증번호는 246810입니다.", "246810"),
        ] {
            assert_eq!(extract_code(sms).as_deref(), Some(code), "{sms}");
        }
        for sms in [
            "您的优惠券验证码：882211",
            "【割引クーポン】認証コード ABCD1234 でご利用ください",
            "인증 완료: 10000원 결제",
        ] {
            assert_eq!(extract_code(sms), None, "{sms}");
        }
    }
    #[test]
    fn skips_unrelated_numbers_promotions_and_ambiguous_codes() {
        for sms in [
            "Order 123456 has shipped",
            "Your promo code is SAVE2026",
            "Промокод SALE2026",
            "Parcel pickup code: 123456",
            "Код отримання посилки: 123456",
            "Balance: 1234.56",
            "Call +380501234567 to get your code",
            "Your code expires on 2026-10-07",
            "OTP: 1234 or 5678",
            "Hello world",
            "https://example.com/code/123456",
            "Votre colis : code de retrait 123456",
            "Kargo takip kodu: 123456",
        ] {
            assert_eq!(extract_code(sms), None, "{sms}");
        }
    }
}
