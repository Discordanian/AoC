pub fn parse_grid(input: &str) -> Vec<Vec<u8>> {
    input
        .lines()
        .map(|line| line.trim())
        .filter(|line| !line.is_empty())
        .map(|line| line.as_bytes().to_vec())
        .collect()
}

pub fn format_grid(grid: &[Vec<u8>]) -> String {
    grid.iter()
        .map(|row| std::str::from_utf8(row).expect("Valid ASCII grid row"))
        .collect::<Vec<&str>>()
        .join("\n")
}

pub fn step_cucumbers(grid: &[Vec<u8>]) -> (Vec<Vec<u8>>, bool) {
    let rows = grid.len();
    let cols = grid[0].len();
    let mut moved = false;

    let mut after_east = grid.to_vec();
    for r in 0..rows {
        for c in 0..cols {
            let next_c = (c + 1) % cols;
            if grid[r][c] == b'>' && grid[r][next_c] == b'.' {
                after_east[r][c] = b'.';
                after_east[r][next_c] = b'>';
                moved = true;
            }
        }
    }

    let mut after_south = after_east.clone();
    for r in 0..rows {
        let next_r = (r + 1) % rows;
        for c in 0..cols {
            if after_east[r][c] == b'v' && after_east[next_r][c] == b'.' {
                after_south[r][c] = b'.';
                after_south[next_r][c] = b'v';
                moved = true;
            }
        }
    }

    (after_south, moved)
}

pub fn process_part1(input: &str) -> usize {
    let mut grid = parse_grid(input);
    let mut steps: usize = 0;

    loop {
        steps += 1;
        let (next_grid, moved) = step_cucumbers(&grid);
        if !moved {
            return steps;
        }
        grid = next_grid;
    }
}

pub fn process_part2(_input: &str) -> usize {
    0
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "v...>>.vv>
.vv>>.vv..
>>.>v>...v
>>v>>.>.v.
v>v.vv.v..
>.>>..v...
.vv..>.>v.
v.v..>>v.v
....v..v.>";

    #[test]
    fn one_d_east_example() {
        let grid0 = parse_grid("...>>>>>...");
        let (grid1, moved1) = step_cucumbers(&grid0);
        assert!(moved1);
        assert_eq!(format_grid(&grid1), "...>>>>.>..");

        let (grid2, moved2) = step_cucumbers(&grid1);
        assert!(moved2);
        assert_eq!(format_grid(&grid2), "...>>>.>.>.");
    }

    #[test]
    fn east_then_south_example() {
        let grid0 = parse_grid(
            "..........
.>v....v..
.......>..
..........",
        );
        let (grid1, moved1) = step_cucumbers(&grid0);
        assert!(moved1);
        assert_eq!(
            format_grid(&grid1),
            "..........
.>........
..v....v>.
.........."
        );
    }

    #[test]
    fn wraparound_example() {
        let mut grid = parse_grid(
            "...>...
.......
......>
v.....>
......>
.......
..vvv..",
        );
        for _ in 0..4 {
            let (next, moved) = step_cucumbers(&grid);
            assert!(moved);
            grid = next;
        }
        assert_eq!(
            format_grid(&grid),
            ">......
..v....
..>.v..
.>.v...
...>...
.......
v......"
        );
    }

    #[test]
    fn part1_example() {
        let result = process_part1(INPUT);
        assert_eq!(result, 58);
    }
}
