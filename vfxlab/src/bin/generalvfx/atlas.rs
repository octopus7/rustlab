//! Assemble a row-major flipbook without touching the desktop or any other job.
//! The edge fade and colour dilation are local to one tile. Neighbouring
//! smoke or sparks must not leak into it under bilinear filtering.
use anyhow::{Result, ensure};
use image::{ImageFormat, RgbaImage};
use std::{fs, path::Path};

pub struct Atlas {
    side: u32,
    image: RgbaImage,
    start: f32,
    duration: f32,
}

impl Atlas {
    pub fn new(side: u32, [w, h]: [u32; 2], start: f32, duration: f32) -> Self {
        Self {
            side,
            image: RgbaImage::new(w * side, h * side),
            start: start.rem_euclid(4.),
            duration,
        }
    }

    pub fn times(&self) -> Vec<f32> {
        let count = self.side * self.side;
        (0..count)
            .map(|i| (self.start + i as f32 * (self.duration / count as f32)).rem_euclid(4.))
            .collect()
    }

    pub fn insert(&mut self, frame: usize, src: &RgbaImage) {
        let (w, h) = src.dimensions();
        // Let trails leave frame gently. Leave two completely clear texels
        // for the sampler even when a bright ribbon reaches the edge.
        let feather = (w.min(h) / 14).clamp(3, 40);
        let ox = (frame as u32 % self.side) * w;
        let oy = (frame as u32 / self.side) * h;
        for (x, y, pixel) in src.enumerate_pixels() {
            let mut color = *pixel;
            if color[3] == 0 {
                // Extend unassociated colour a texel around the silhouette.
                // Only opaque neighbours of the original frame participate.
                let left = x.saturating_sub(1);
                let top = y.saturating_sub(1);
                let mut best = 0;
                for yy in top..=(y + 1).min(h - 1) {
                    for xx in left..=(x + 1).min(w - 1) {
                        let neighbor = src.get_pixel(xx, yy);
                        if neighbor[3] > best {
                            color = *neighbor;
                            best = neighbor[3];
                        }
                    }
                }
                color[3] = 0;
            } else {
                let edge = x.min(w - 1 - x).min(y.min(h - 1 - y));
                if edge < feather {
                    let s = edge.saturating_sub(1) as f32 / (feather - 1) as f32;
                    color[3] = (color[3] as f32 * s * s * (3. - 2. * s)).round() as u8;
                }
            }
            self.image.put_pixel(ox + x, oy + y, color);
        }
    }

    pub fn save(&self, dir: &Path, id: &str) -> Result<()> {
        ensure!(
            self.image.pixels().any(|p| p[3] > 0),
            "No visible pixels. Include a sprite, beam, plane or mesh layer in the shot."
        );
        let n = self.side;
        let count = n * n;
        let w = self.image.width() / n;
        let h = self.image.height() / n;
        let start = self.start;
        let duration = self.duration;
        let file = format!("{id}_{n}x{n}.png");
        let temp = dir.join("flipbook.tmp");
        self.image.save_with_format(&temp, ImageFormat::Png)?;
        fs::rename(temp, dir.join(&file))?;
        fs::write(
            dir.join("flipbook.toml"),
            format!(
                "texture = \"{file}\"\ncolumns = {n}\nrows = {n}\ntile_width = {w}\ntile_height = {h}\nframes = {count}\nfps = {}\nstart = {start:?}\nduration = {duration:?}\norder = \"row-major, top left\"\ncolor = \"sRGB\"\nalpha = \"straight\"\n",
                count as f32 / duration
            ),
        )?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use image::Rgba;

    #[test]
    fn grid_starts_at_requested_time_and_never_duplicates_endpoint() {
        let times = |start, duration| Atlas::new(2, [8, 8], start, duration).times();
        assert_eq!(times(0., 4.), [0., 1., 2., 3.]);
        assert_eq!(times(2.25, 4.), [2.25, 3.25, 0.25, 1.25]);
        assert_eq!(times(1.25, 0.5), [1.25, 1.375, 1.5, 1.625]);
    }
    #[test]
    fn frame_borders_are_independent_and_coverage_is_preserved() {
        let mut atlas = Atlas::new(2, [12, 9], 0., 4.);
        let mut src = RgbaImage::new(12, 9);
        src.put_pixel(4, 4, Rgba([225, 55, 45, 159]));
        src.put_pixel(11, 0, Rgba([1, 2, 3, 255]));
        atlas.insert(2, &src);
        assert_eq!(atlas.image.get_pixel(4, 13).0, [225, 55, 45, 159]);
        assert_eq!(atlas.image.get_pixel(5, 13).0, [225, 55, 45, 0]);
        assert_eq!(atlas.image.get_pixel(11, 9)[3], 0);
        assert_eq!(atlas.image.get_pixel(12, 9).0, [0; 4]);
    }
}
