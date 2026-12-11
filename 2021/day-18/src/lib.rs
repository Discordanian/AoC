use std::fmt;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum SnailNum {
    Regular(u64),
    Pair(Box<SnailNum>, Box<SnailNum>),
}

impl fmt::Display for SnailNum {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            SnailNum::Regular(n) => write!(f, "{}", n),
            SnailNum::Pair(left, right) => write!(f, "[{},{}]", left, right),
        }
    }
}

impl SnailNum {
    fn add_leftmost(&mut self, val: u64) {
        match self {
            SnailNum::Regular(n) => *n += val,
            SnailNum::Pair(left, _) => left.add_leftmost(val),
        }
    }

    fn add_rightmost(&mut self, val: u64) {
        match self {
            SnailNum::Regular(n) => *n += val,
            SnailNum::Pair(_, right) => right.add_rightmost(val),
        }
    }

    pub fn explode(&mut self, depth: usize) -> Option<(Option<u64>, Option<u64>)> {
        match self {
            SnailNum::Regular(_) => None,
            SnailNum::Pair(left, right) => {
                if depth >= 4
                    && let (SnailNum::Regular(l), SnailNum::Regular(r)) =
                        (left.as_ref(), right.as_ref())
                {
                    let l_val = *l;
                    let r_val = *r;
                    *self = SnailNum::Regular(0);
                    return Some((Some(l_val), Some(r_val)));
                }
                if let Some((carry_l, carry_r)) = left.explode(depth + 1) {
                    if let Some(r_val) = carry_r {
                        right.add_leftmost(r_val);
                    }
                    return Some((carry_l, None));
                }
                if let Some((carry_l, carry_r)) = right.explode(depth + 1) {
                    if let Some(l_val) = carry_l {
                        left.add_rightmost(l_val);
                    }
                    return Some((None, carry_r));
                }
                None
            }
        }
    }

    pub fn split(&mut self) -> bool {
        match self {
            SnailNum::Regular(n) => {
                if *n >= 10 {
                    let left_val = *n / 2;
                    let right_val = (*n + 1) / 2;
                    *self = SnailNum::Pair(
                        Box::new(SnailNum::Regular(left_val)),
                        Box::new(SnailNum::Regular(right_val)),
                    );
                    true
                } else {
                    false
                }
            }
            SnailNum::Pair(left, right) => left.split() || right.split(),
        }
    }

    pub fn reduce(&mut self) {
        loop {
            if self.explode(0).is_some() {
                continue;
            }
            if self.split() {
                continue;
            }
            break;
        }
    }

    pub fn magnitude(&self) -> u64 {
        match self {
            SnailNum::Regular(n) => *n,
            SnailNum::Pair(left, right) => 3 * left.magnitude() + 2 * right.magnitude(),
        }
    }
}

fn parse_bytes(bytes: &[u8], pos: &mut usize) -> SnailNum {
    if bytes[*pos] == b'[' {
        *pos += 1;
        let left = parse_bytes(bytes, pos);
        assert_eq!(bytes[*pos], b',');
        *pos += 1;
        let right = parse_bytes(bytes, pos);
        assert_eq!(bytes[*pos], b']');
        *pos += 1;
        SnailNum::Pair(Box::new(left), Box::new(right))
    } else {
        let mut val: u64 = 0;
        let start = *pos;
        while *pos < bytes.len() && bytes[*pos].is_ascii_digit() {
            val = val * 10 + (bytes[*pos] - b'0') as u64;
            *pos += 1;
        }
        assert!(*pos > start, "Expected digit at position {}", start);
        SnailNum::Regular(val)
    }
}

pub fn parse_snail_num(line: &str) -> SnailNum {
    let bytes = line.trim().as_bytes();
    let mut pos: usize = 0;
    let num = parse_bytes(bytes, &mut pos);
    assert_eq!(pos, bytes.len());
    num
}

pub fn add(left: SnailNum, right: SnailNum) -> SnailNum {
    let mut sum = SnailNum::Pair(Box::new(left), Box::new(right));
    sum.reduce();
    sum
}

pub fn sum_list(input: &str) -> SnailNum {
    let mut iter = input
        .lines()
        .map(|l| l.trim())
        .filter(|l| !l.is_empty())
        .map(parse_snail_num);
    let first = iter.next().expect("At least one snailfish number");
    iter.fold(first, add)
}

pub fn process_part1(input: &str) -> u64 {
    sum_list(input).magnitude()
}

pub fn process_part2(input: &str) -> u64 {
    let nums: Vec<SnailNum> = input
        .lines()
        .map(|l| l.trim())
        .filter(|l| !l.is_empty())
        .map(parse_snail_num)
        .collect();

    let mut max_mag: u64 = 0;
    for i in 0..nums.len() {
        for j in 0..nums.len() {
            if i != j {
                let mag = add(nums[i].clone(), nums[j].clone()).magnitude();
                if mag > max_mag {
                    max_mag = mag;
                }
            }
        }
    }

    max_mag
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "[[[0,[5,8]],[[1,7],[9,6]]],[[4,[1,2]],[[1,4],2]]]
[[[5,[2,8]],4],[5,[[9,9],0]]]
[6,[[[6,2],[5,6]],[[7,6],[4,7]]]]
[[[6,[0,7]],[0,9]],[4,[9,[9,0]]]]
[[[7,[6,4]],[3,[1,3]]],[[[5,5],1],9]]
[[6,[[7,3],[3,2]]],[[[3,8],[5,7]],4]]
[[[[5,4],[7,7]],8],[[8,3],8]]
[[9,3],[[9,9],[6,[4,9]]]]
[[2,[[7,7],7]],[[5,8],[[9,3],[0,2]]]]
[[[[5,2],5],[8,[3,7]]],[[5,[7,5]],[4,4]]]";

    #[test]
    fn explode_examples() {
        let cases = [
            ("[[[[[9,8],1],2],3],4]", "[[[[0,9],2],3],4]"),
            ("[7,[6,[5,[4,[3,2]]]]]", "[7,[6,[5,[7,0]]]]"),
            ("[[6,[5,[4,[3,2]]]],1]", "[[6,[5,[7,0]]],3]"),
            (
                "[[3,[2,[1,[7,3]]]],[6,[5,[4,[3,2]]]]]",
                "[[3,[2,[8,0]]],[9,[5,[4,[3,2]]]]]",
            ),
            (
                "[[3,[2,[8,0]]],[9,[5,[4,[3,2]]]]]",
                "[[3,[2,[8,0]]],[9,[5,[7,0]]]]",
            ),
        ];

        for (before, expected) in cases {
            let mut num = parse_snail_num(before);
            assert!(num.explode(0).is_some());
            assert_eq!(num.to_string(), expected);
        }
    }

    #[test]
    fn addition_reduction_example() {
        let left = parse_snail_num("[[[[4,3],4],4],[7,[[8,4],9]]]");
        let right = parse_snail_num("[1,1]");
        let sum = add(left, right);
        assert_eq!(sum.to_string(), "[[[[0,7],4],[[7,8],[6,0]]],[8,1]]");
    }

    #[test]
    fn list_sum_examples() {
        let list1 = "[1,1]\n[2,2]\n[3,3]\n[4,4]";
        assert_eq!(sum_list(list1).to_string(), "[[[[1,1],[2,2]],[3,3]],[4,4]]");

        let list2 = "[1,1]\n[2,2]\n[3,3]\n[4,4]\n[5,5]";
        assert_eq!(sum_list(list2).to_string(), "[[[[3,0],[5,3]],[4,4]],[5,5]]");

        let list3 = "[1,1]\n[2,2]\n[3,3]\n[4,4]\n[5,5]\n[6,6]";
        assert_eq!(sum_list(list3).to_string(), "[[[[5,0],[7,4]],[5,5]],[6,6]]");
    }

    #[test]
    fn magnitude_examples() {
        let cases = [
            ("[9,1]", 29),
            ("[1,9]", 21),
            ("[[9,1],[1,9]]", 129),
            ("[[1,2],[[3,4],5]]", 143),
            ("[[[[0,7],4],[[7,8],[6,0]]],[8,1]]", 1384),
            ("[[[[1,1],[2,2]],[3,3]],[4,4]]", 445),
            ("[[[[3,0],[5,3]],[4,4]],[5,5]]", 791),
            ("[[[[5,0],[7,4]],[5,5]],[6,6]]", 1137),
            (
                "[[[[8,7],[7,7]],[[8,6],[7,7]]],[[[0,7],[6,6]],[8,7]]]",
                3488,
            ),
        ];

        for (expr, expected) in cases {
            assert_eq!(parse_snail_num(expr).magnitude(), expected);
        }
    }

    #[test]
    fn part1_example() {
        assert_eq!(
            sum_list(INPUT).to_string(),
            "[[[[6,6],[7,6]],[[7,7],[7,0]]],[[[7,7],[7,7]],[[7,8],[9,9]]]]"
        );
        let result = process_part1(INPUT);
        assert_eq!(result, 4140);
    }

    #[test]
    fn part2_example() {
        let best_pair = add(
            parse_snail_num("[[2,[[7,7],7]],[[5,8],[[9,3],[0,2]]]]"),
            parse_snail_num("[[[0,[5,8]],[[1,7],[9,6]]],[[4,[1,2]],[[1,4],2]]]"),
        );
        assert_eq!(
            best_pair.to_string(),
            "[[[[7,8],[6,6]],[[6,0],[7,7]]],[[[7,8],[8,8]],[[7,9],[0,6]]]]"
        );
        assert_eq!(best_pair.magnitude(), 3993);

        let result = process_part2(INPUT);
        assert_eq!(result, 3993);
    }
}
