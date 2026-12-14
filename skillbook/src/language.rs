use crate::page::*;
use anyhow::{Context, Result};
use eframe::egui::{self, Align2, Key, Rect, Stroke, Ui, vec2};
use std::{fs, path::PathBuf};

#[derive(Clone, Copy, Debug, PartialEq, Eq, clap::ValueEnum)]
pub enum Lang {
    En,
    Ko,
    Ja,
}
impl Lang {
    const ALL: [Self; 3] = [Self::En, Self::Ko, Self::Ja];
    pub fn pick<T>(self, en: T, ko: T, ja: T) -> T {
        match self {
            Self::En => en,
            Self::Ko => ko,
            Self::Ja => ja,
        }
    }
    fn code(self) -> &'static str {
        self.pick("en", "ko", "ja")
    }
    pub fn name(self) -> &'static str {
        self.pick("English", "한국어", "日本語")
    }
    pub fn subtitle(self) -> &'static str {
        self.pick("Skillbook", "스킬북", "スキルブック")
    }
    fn from_tag(tag: &str) -> Option<Self> {
        let base = tag.trim().split(['-', '_', '.']).next()?;
        Self::ALL
            .into_iter()
            .find(|v| base.eq_ignore_ascii_case(v.code()))
    }
    #[cfg(any(windows, test))]
    fn from_primary(id: u16) -> Self {
        match id & 0x03ff {
            0x12 => Self::Ko,
            0x11 => Self::Ja,
            _ => Self::En,
        }
    }
    #[cfg(windows)]
    pub fn detect() -> Self {
        // SAFETY: GetUserDefaultUILanguage takes no arguments and returns a LANGID by value.
        Self::from_primary(unsafe { windows_sys::Win32::Globalization::GetUserDefaultUILanguage() })
    }
    #[cfg(not(windows))]
    pub fn detect() -> Self {
        ["LC_ALL", "LC_MESSAGES", "LANG"]
            .iter()
            .filter_map(|key| std::env::var(key).ok())
            .find(|s| !s.trim().is_empty())
            .and_then(|s| Self::from_tag(&s))
            .unwrap_or(Self::En)
    }
}
pub struct Language {
    pub current: Lang,
    pub draft: Option<Lang>,
    pub first: bool,
    path: Option<PathBuf>,
    focus: bool,
    failed: bool,
}
impl Language {
    pub fn startup() -> Self {
        let dir = std::env::var_os("LOCALAPPDATA")
            .or_else(|| std::env::var_os("XDG_CONFIG_HOME"))
            .map(PathBuf::from)
            .or_else(|| std::env::home_dir().map(|v| v.join(".config")));
        Self::load(
            dir.map(|path| path.join("Skillbook").join("language.txt")),
            Lang::detect,
        )
    }
    fn load(path: Option<PathBuf>, detect: impl FnOnce() -> Lang) -> Self {
        let saved = path
            .as_ref()
            .and_then(|p| fs::read_to_string(p).ok())
            .and_then(|s| Lang::from_tag(&s));
        let current = saved.unwrap_or_else(detect);
        Self {
            current,
            draft: saved.is_none().then_some(current),
            first: saved.is_none(),
            path,
            focus: true,
            failed: false,
        }
    }
    pub fn offline(current: Lang, picker: bool) -> Self {
        Self {
            current,
            draft: picker.then_some(current),
            first: picker,
            path: None,
            focus: true,
            failed: false,
        }
    }
    pub fn open(&mut self) {
        self.draft = Some(self.current);
        self.focus = true;
        self.failed = false;
    }
    fn cancel(&mut self) {
        if !self.first {
            self.draft = None;
        }
    }
    fn confirm(&mut self) -> Result<()> {
        let Some(lang) = self.draft else {
            return Ok(());
        };
        if let Some(path) = &self.path {
            fs::create_dir_all(path.parent().context("Missing settings directory")?)?;
            let staging = path.with_extension(format!("{}.tmp", std::process::id()));
            fs::write(&staging, lang.code())?;
            fs::rename(staging, path)?;
        }
        self.current = lang;
        self.draft = None;
        self.first = false;
        Ok(())
    }
    pub fn picker(&mut self, ui: &mut Ui) {
        let Some(mut selected) = self.draft else {
            return;
        };
        let edge = ui.max_rect();
        let k = (edge.width() / 710.)
            .min(edge.height() / 640.)
            .clamp(0.1, 1.6);
        let center = edge.center();
        let at = |x, y| center + vec2(x * k, y * k);
        let p = ui.painter().clone();
        p.rect_filled(edge, 0, BASE);
        for j in (0..44).rev() {
            let level = (44 - j) as u8;
            p.circle_filled(
                center,
                (233. + 8. * j as f32) * k,
                egui::Color32::from_rgb(10, 18 + level / 2, 25 + level / 2),
            );
        }
        for r in [315., 319., 362.] {
            p.circle_stroke(center, r * k, Stroke::new(k, RULE));
        }
        let card = Rect::from_center_size(center, vec2(464., 484.) * k);
        p.rect_filled(card, 7, PAPER);
        border(&p, card, BRASS);
        border(&p, card.shrink(6. * k), RULE);
        for s in [-1., 1.] {
            diamond(&p, at(0., 242. * s), 7. * k, 6. * k, PAPER, GOLD);
        }
        book_icon(&p, at(-72., -191.), k);
        title(
            &p,
            at(20., -190.),
            Align2::CENTER_CENTER,
            "S K I L L B O O K",
            15. * k,
            GOLD,
        );
        let key = |key| ui.input(|i| i.key_pressed(key));
        let escape = key(Key::Escape);
        if self.first && escape {
            self.focus = true;
        }
        let next = key(Key::ArrowDown) || key(Key::ArrowRight);
        let prev = key(Key::ArrowUp) || key(Key::ArrowLeft);
        if next || prev {
            let i = Lang::ALL.iter().position(|v| *v == selected).unwrap();
            selected = Lang::ALL[(i + if next { 1 } else { 2 }) % 3];
            self.focus = true;
        }
        title(
            &p,
            at(0., -128.),
            Align2::CENTER_CENTER,
            selected.pick("Choose a language", "언어 선택", "言語を選択"),
            26. * k,
            IVORY,
        );
        let entries = Lang::ALL
            .into_iter()
            .enumerate()
            .map(|(index, lang)| {
                let rect =
                    Rect::from_center_size(at(0., -56. + index as f32 * 60.), vec2(350., 49.) * k);
                let response = ui
                    .interact(
                        rect,
                        ui.id().with(("language", lang.code())),
                        egui::Sense::click(),
                    )
                    .on_hover_cursor(egui::CursorIcon::PointingHand);
                if response.clicked() {
                    selected = lang;
                    self.focus = true;
                }
                (lang, response)
            })
            .collect::<Vec<_>>();
        for (lang, response) in entries {
            let checked = selected == lang;
            response.widget_info(|| {
                egui::WidgetInfo::selected(
                    egui::WidgetType::RadioButton,
                    true,
                    checked,
                    lang.name(),
                )
            });
            if checked && self.focus {
                response.request_focus();
            }
            let rect = response.rect;
            let focus = response.has_focus();
            p.rect_filled(
                rect,
                4,
                if checked {
                    ACTIVE
                } else if response.hovered() {
                    RULE
                } else {
                    BASE
                },
            );
            border(
                &p,
                rect,
                if focus {
                    GOLD
                } else if checked {
                    TEAL
                } else {
                    RULE
                },
            );
            let radio = rect.left_center() + vec2(31. * k, 0.);
            p.circle_stroke(
                radio,
                9. * k,
                Stroke::new(1.55 * k, if checked { TEAL } else { MUTED }),
            );
            if checked {
                p.circle_filled(radio, 5.4 * k, TEAL);
            }
            label(
                &p,
                radio + vec2(29. * k, 0.),
                Align2::LEFT_CENTER,
                lang.name(),
                17. * k,
                if checked { IVORY } else { TEXT },
            );
        }
        self.focus = false;
        self.draft = Some(selected);
        if self.failed {
            label(
                &p,
                at(0., 109.),
                Align2::CENTER_CENTER,
                selected.pick(
                    "Could not save your settings.",
                    "설정을 저장하지 못했습니다.",
                    "設定を保存できませんでした。",
                ),
                14. * k,
                GOLD,
            );
        }
        let action = |ui: &mut Ui, x, w, text: &str, primary| {
            let bounds = Rect::from_center_size(at(x, 159.), vec2(w, 46.) * k);
            let text =
                egui::RichText::new(text)
                    .size(17. * k)
                    .color(if primary { BASE } else { TEXT });
            ui.put(
                bounds,
                egui::Button::new(text).fill(if primary { GOLD } else { RULE }),
            )
        };
        let confirm = selected.pick("Confirm", "확인", "決定");
        let yes = if self.first {
            action(ui, 0., 350., confirm, true)
        } else {
            action(ui, 92., 166., confirm, true)
        };
        let cancel = !self.first
            && action(
                ui,
                -92.,
                166.,
                selected.pick("Cancel", "취소", "キャンセル"),
                false,
            )
            .clicked();
        if cancel || escape {
            self.cancel();
        } else if yes.clicked() {
            self.failed = self.confirm().is_err();
        }
        if self.draft.is_none() {
            ui.ctx().request_repaint();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn display_languages() {
        for (id, expected) in [
            (0x0412, Lang::Ko),
            (0x0411, Lang::Ja),
            (0x0809, Lang::En),
            (0x0413, Lang::En),
        ] {
            assert_eq!(Lang::from_primary(id), expected);
        }
        assert_eq!(Lang::from_tag("KO-kr"), Some(Lang::Ko));
        assert_eq!(Lang::from_tag("ja_JP.UTF-8"), Some(Lang::Ja));
    }
    #[test]
    fn first_focus_exclusive_selection_confirm_reload_and_cancel() -> Result<()> {
        use egui::{Event, Key, Modifiers, PointerButton, pos2};
        let root = crate::capture::reserve(std::path::Path::new("captures/tests"))?;
        let path = root.join("settings/language.txt");
        let ctx = egui::Context::default();
        fonts(&ctx);
        let frame = |language: &mut Language, events| {
            let input = egui::RawInput {
                events,
                screen_rect: Some(Rect::from_min_size(egui::Pos2::ZERO, vec2(1000., 640.))),
                ..Default::default()
            };
            ctx.run_ui(input, |ui| {
                language.picker(ui);
                if let Some(draft) = language.draft {
                    assert!(ui.memory(|m| m.has_focus(ui.id().with(("language", draft.code())))));
                }
            })
            .drop_without_applying_deltas();
        };
        let click = |x, y| {
            let pos = pos2(x, y);
            let mut ev = vec![Event::PointerMoved(pos)];
            for pressed in [true, false] {
                ev.push(Event::PointerButton {
                    pos,
                    button: PointerButton::Primary,
                    pressed,
                    modifiers: Modifiers::NONE,
                });
            }
            ev
        };
        let keyboard = |key| {
            [true, false]
                .map(|pressed| Event::Key {
                    key,
                    physical_key: None,
                    pressed,
                    repeat: false,
                    modifiers: Modifiers::NONE,
                })
                .to_vec()
        };
        for l in Lang::ALL {
            let mut picker = Language::load(Some(path.clone()), || l);
            frame(&mut picker, vec![]);
            assert_eq!(picker.draft, Some(l));
            assert!(!path.exists());
        }
        let mut setting = Language::load(Some(path.clone()), || Lang::Ko);
        frame(&mut setting, vec![]);
        frame(&mut setting, keyboard(Key::ArrowDown));
        assert_eq!(setting.draft, Some(Lang::Ja));
        frame(&mut setting, click(634., 264.));
        assert_eq!(setting.draft, Some(Lang::En));
        assert_eq!(setting.current, Lang::Ko);
        frame(&mut setting, keyboard(Key::Escape));
        assert!(setting.first && !path.exists());
        frame(&mut setting, click(500., 479.));
        assert!(setting.draft.is_none());
        assert_eq!(fs::read_to_string(&path)?, "en");
        let mut saved = Language::load(Some(path.clone()), || panic!("Must reuse saved language"));
        assert!(!saved.first);
        saved.open();
        frame(&mut saved, vec![]);
        frame(&mut saved, click(393., 384.));
        assert_eq!(saved.draft, Some(Lang::Ja));
        frame(&mut saved, click(408., 479.));
        assert!(saved.draft.is_none());
        assert_eq!(saved.current, Lang::En);
        assert_eq!(fs::read_to_string(&path)?, "en");
        saved.open();
        frame(&mut saved, vec![]);
        frame(&mut saved, click(393., 384.));
        frame(&mut saved, click(592., 479.));
        assert_eq!(saved.current, Lang::Ja);
        assert_eq!(fs::read_to_string(&path)?, "ja");
        Ok(())
    }
}
