pub fn parse_input(input: &str) -> (Vec<u8>, Vec<Vec<u8>>) {
    let parts: Vec<&str> = input.trim().split("\n\n").collect();
    assert_eq!(parts.len(), 2);

    let algo: Vec<u8> = parts[0]
        .chars()
        .filter(|&c| c == '.' || c == '#')
        .map(|c| if c == '#' { 1 } else { 0 })
        .collect();
    assert_eq!(algo.len(), 512);

    let grid: Vec<Vec<u8>> = parts[1]
        .lines()
        .map(|line| line.trim())
        .filter(|line| !line.is_empty())
        .map(|line| line.chars().map(|c| if c == '#' { 1 } else { 0 }).collect())
        .collect();

    (algo, grid)
}

pub fn window_index(grid: &[Vec<u8>], bg: u8, r: isize, c: isize) -> usize {
    let height = grid.len() as isize;
    let width = grid[0].len() as isize;
    let mut idx: usize = 0;

    for dr in -1..=1 {
        for dc in -1..=1 {
            let nr = r + dr;
            let nc = c + dc;
            let bit = if nr >= 0 && nr < height && nc >= 0 && nc < width {
                grid[nr as usize][nc as usize]
            } else {
                bg
            };
            idx = (idx << 1) | (bit as usize);
        }
    }

    idx
}

pub fn enhance_step(algo: &[u8], grid: &[Vec<u8>], bg: u8) -> (Vec<Vec<u8>>, u8) {
    let height = grid.len();
    let width = grid[0].len();
    let mut next_grid: Vec<Vec<u8>> = vec![vec![0; width + 2]; height + 2];

    for out_r in 0..(height + 2) {
        for out_c in 0..(width + 2) {
            let idx = window_index(grid, bg, out_r as isize - 1, out_c as isize - 1);
            next_grid[out_r][out_c] = algo[idx];
        }
    }

    let next_bg = if bg == 0 { algo[0] } else { algo[511] };
    (next_grid, next_bg)
}

pub fn enhance_n(input: &str, steps: usize) -> usize {
    let (algo, mut grid) = parse_input(input);
    let mut bg: u8 = 0;

    for _ in 0..steps {
        (grid, bg) = enhance_step(&algo, &grid, bg);
    }

    assert_eq!(bg, 0, "Infinite background is lit");
    grid.iter()
        .map(|row| row.iter().map(|&b| b as usize).sum::<usize>())
        .sum()
}

pub fn process_part1(input: &str) -> usize {
    enhance_n(input, 2)
}

pub fn process_part2(input: &str) -> usize {
    enhance_n(input, 50)
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "..#.#..#####.#.#.#.###.##.....###.##.#..###.####..#####..#....#..#..##..##
#..######.###...####..#..#####..##..#.#####...##.#.#..#.##..#.#......#.###
.######.###.####...#.##.##..#..#..#####.....#.#....###..#.##......#.....#.
.#..#..##..#...##.######.####.####.#.#...#.......#..#.#.#...####.##.#.....
.#..#...##.#.##..#...##.#.##..###.#......#.#.......#.#.#.####.###.##...#..
...####.#..#..#.##.#....##..#.####....##...##..#...#......#.#.......#.....
..##..####..#...#.#.#...##..#.#..###..#####........#..####......#..#

#..#.
#....
##..#
..#..
..###";

    #[test]
    fn center_pixel_example() {
        let (algo, grid) = parse_input(INPUT);
        let idx = window_index(&grid, 0, 2, 2);
        assert_eq!(idx, 34);
        assert_eq!(algo[idx], 1);
    }

    #[test]
    fn part1_example() {
        assert_eq!(enhance_n(INPUT, 1), 24);
        let result = process_part1(INPUT);
        assert_eq!(result, 35);
    }

    #[test]
    fn flashing_background_example() {
        let mut algo: Vec<u8> = vec![0; 512];
        algo[0] = 1;
        let grid: Vec<Vec<u8>> = vec![vec![0]];

        let (grid1, bg1) = enhance_step(&algo, &grid, 0);
        assert_eq!(bg1, 1);
        assert!(grid1.iter().all(|row| row.iter().all(|&b| b == 1)));

        let (grid2, bg2) = enhance_step(&algo, &grid1, bg1);
        assert_eq!(bg2, 0);
        let lit: usize = grid2
            .iter()
            .map(|row| row.iter().map(|&b| b as usize).sum::<usize>())
            .sum();
        assert_eq!(lit, 0);
    }

    #[test]
    fn part2_example() {
        let result = process_part2(INPUT);
        assert_eq!(result, 3351);
    }
}
