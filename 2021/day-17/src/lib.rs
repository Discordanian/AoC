#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TargetArea {
    pub x_min: i32,
    pub x_max: i32,
    pub y_min: i32,
    pub y_max: i32,
}

pub fn parse_target(input: &str) -> TargetArea {
    let coords = input
        .trim()
        .strip_prefix("target area: ")
        .expect("Starts with 'target area: '");
    let parts: Vec<&str> = coords.split(", ").collect();
    let x_range: Vec<i32> = parts[0]
        .strip_prefix("x=")
        .expect("Starts with 'x='")
        .split("..")
        .map(|s| s.parse::<i32>().expect("Valid x integer"))
        .collect();
    let y_range: Vec<i32> = parts[1]
        .strip_prefix("y=")
        .expect("Starts with 'y='")
        .split("..")
        .map(|s| s.parse::<i32>().expect("Valid y integer"))
        .collect();

    let target = TargetArea {
        x_min: x_range[0],
        x_max: x_range[1],
        y_min: y_range[0],
        y_max: y_range[1],
    };

    assert!(target.x_min <= target.x_max);
    assert!(target.y_min <= target.y_max);
    assert!(target.x_min > 0);
    assert!(target.y_max < 0);

    target
}

pub fn simulate_shot(target: &TargetArea, mut vx: i32, mut vy: i32) -> Option<i32> {
    let mut x: i32 = 0;
    let mut y: i32 = 0;
    let mut max_y: i32 = 0;

    loop {
        x += vx;
        y += vy;
        if y > max_y {
            max_y = y;
        }
        if vx > 0 {
            vx -= 1;
        } else if vx < 0 {
            vx += 1;
        }
        vy -= 1;

        if x >= target.x_min && x <= target.x_max && y >= target.y_min && y <= target.y_max {
            return Some(max_y);
        }

        if y < target.y_min && vy <= 0 {
            return None;
        }
        if x > target.x_max && vx >= 0 {
            return None;
        }
        if vx == 0 && x < target.x_min {
            return None;
        }
    }
}

pub fn process_part1(input: &str) -> i32 {
    let target = parse_target(input);
    let mut best_y: Option<i32> = None;

    for vx in 1..=target.x_max {
        for vy in target.y_min..=-target.y_min {
            if let Some(max_y) = simulate_shot(&target, vx, vy) {
                best_y = Some(match best_y {
                    Some(prev) => prev.max(max_y),
                    None => max_y,
                });
            }
        }
    }

    best_y.expect("At least one valid trajectory")
}

pub fn process_part2(input: &str) -> usize {
    let target = parse_target(input);
    let mut count: usize = 0;

    for vx in 1..=target.x_max {
        for vy in target.y_min..=-target.y_min {
            if simulate_shot(&target, vx, vy).is_some() {
                count += 1;
            }
        }
    }

    count
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "target area: x=20..30, y=-10..-5";

    #[test]
    fn sample_trajectories() {
        let target = parse_target(INPUT);
        assert_eq!(
            target,
            TargetArea {
                x_min: 20,
                x_max: 30,
                y_min: -10,
                y_max: -5,
            }
        );
        assert!(simulate_shot(&target, 7, 2).is_some());
        assert!(simulate_shot(&target, 6, 3).is_some());
        assert_eq!(simulate_shot(&target, 6, 9), Some(45));
        assert_eq!(simulate_shot(&target, 6, 10), None);
    }

    #[test]
    fn part1_example() {
        let result = process_part1(INPUT);
        assert_eq!(result, 45);
    }

    #[test]
    fn part2_example() {
        let result = process_part2(INPUT);
        assert_eq!(result, 112);
    }
}
