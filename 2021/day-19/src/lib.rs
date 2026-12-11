use std::collections::HashSet;

pub type Point = [i32; 3];

pub fn parse_scanners(input: &str) -> Vec<Vec<Point>> {
    let mut scanners: Vec<Vec<Point>> = Vec::new();

    for block in input.trim().split("\n\n") {
        let block = block.trim();
        if block.is_empty() {
            continue;
        }
        let mut beacons: Vec<Point> = Vec::new();
        for line in block.lines().skip(1) {
            let line = line.trim();
            if line.is_empty() {
                continue;
            }
            let coords: Vec<i32> = line
                .split(',')
                .map(|s| s.parse::<i32>().expect("Valid coordinate integer"))
                .collect();
            assert_eq!(coords.len(), 3);
            beacons.push([coords[0], coords[1], coords[2]]);
        }
        beacons.sort_unstable();
        beacons.dedup();
        scanners.push(beacons);
    }

    scanners
}

pub fn rotate(p: Point, rot: usize) -> Point {
    let [x, y, z] = p;
    match rot {
        0 => [x, y, z],
        1 => [x, -z, y],
        2 => [x, -y, -z],
        3 => [x, z, -y],
        4 => [-x, -y, z],
        5 => [-x, -z, -y],
        6 => [-x, y, -z],
        7 => [-x, z, y],
        8 => [y, -x, z],
        9 => [y, -z, -x],
        10 => [y, x, -z],
        11 => [y, z, x],
        12 => [-y, x, z],
        13 => [-y, -z, x],
        14 => [-y, -x, -z],
        15 => [-y, z, -x],
        16 => [z, y, -x],
        17 => [z, x, y],
        18 => [z, -y, x],
        19 => [z, -x, -y],
        20 => [-z, y, x],
        21 => [-z, -x, y],
        22 => [-z, -y, -x],
        23 => [-z, x, -y],
        _ => panic!("Invalid rotation index: {}", rot),
    }
}

fn squared_distances(beacons: &[Point]) -> Vec<i64> {
    let mut dists: Vec<i64> = Vec::with_capacity(beacons.len() * beacons.len() / 2);

    for i in 0..beacons.len() {
        for j in (i + 1)..beacons.len() {
            let dx = (beacons[i][0] - beacons[j][0]) as i64;
            let dy = (beacons[i][1] - beacons[j][1]) as i64;
            let dz = (beacons[i][2] - beacons[j][2]) as i64;
            dists.push(dx * dx + dy * dy + dz * dz);
        }
    }

    dists.sort_unstable();
    dists
}

fn shared_distance_count(a: &[i64], b: &[i64]) -> usize {
    let mut i: usize = 0;
    let mut j: usize = 0;
    let mut count: usize = 0;

    while i < a.len() && j < b.len() {
        if a[i] == b[j] {
            count += 1;
            i += 1;
            j += 1;
        } else if a[i] < b[j] {
            i += 1;
        } else {
            j += 1;
        }
    }

    count
}

fn try_align(aligned: &[Point], candidate_rot: &[Point], offsets_buf: &mut Vec<Point>) -> Option<Point> {
    offsets_buf.clear();
    for &pa in aligned {
        for &pb in candidate_rot {
            offsets_buf.push([pa[0] - pb[0], pa[1] - pb[1], pa[2] - pb[2]]);
        }
    }

    offsets_buf.sort_unstable();

    let mut run_len: usize = 0;
    let mut prev: Option<Point> = None;
    for &off in offsets_buf.iter() {
        if prev == Some(off) {
            run_len += 1;
            if run_len >= 12 {
                return Some(off);
            }
        } else {
            prev = Some(off);
            run_len = 1;
        }
    }

    None
}

pub fn assemble_map(input: &str) -> (HashSet<Point>, Vec<Point>) {
    let scanners = parse_scanners(input);
    assert!(!scanners.is_empty());

    let n = scanners.len();
    let dist_sets: Vec<Vec<i64>> = scanners.iter().map(|b| squared_distances(b)).collect();
    let all_rotations: Vec<Vec<Vec<Point>>> = scanners
        .iter()
        .map(|beacons| {
            (0..24)
                .map(|r| beacons.iter().map(|&p| rotate(p, r)).collect())
                .collect()
        })
        .collect();

    let mut aligned: Vec<Option<(Vec<Point>, Point)>> = vec![None; n];
    aligned[0] = Some((scanners[0].clone(), [0, 0, 0]));
    let mut queue: Vec<usize> = vec![0];
    let mut offsets_buf: Vec<Point> = Vec::with_capacity(1024);

    while let Some(a_idx) = queue.pop() {
        let a_beacons = aligned[a_idx].as_ref().unwrap().0.clone();

        for b_idx in 0..n {
            if aligned[b_idx].is_some() {
                continue;
            }
            if shared_distance_count(&dist_sets[a_idx], &dist_sets[b_idx]) < 66 {
                continue;
            }

            for rot in 0..24 {
                if let Some(offset) =
                    try_align(&a_beacons, &all_rotations[b_idx][rot], &mut offsets_buf)
                {
                    let b_global: Vec<Point> = all_rotations[b_idx][rot]
                        .iter()
                        .map(|&p| [p[0] + offset[0], p[1] + offset[1], p[2] + offset[2]])
                        .collect();
                    aligned[b_idx] = Some((b_global, offset));
                    queue.push(b_idx);
                    break;
                }
            }
        }
    }

    assert!(
        aligned.iter().all(|s| s.is_some()),
        "All scanners must be aligned"
    );

    let mut beacons: HashSet<Point> = HashSet::new();
    let mut scanner_positions: Vec<Point> = Vec::with_capacity(n);

    for entry in aligned {
        let (global_beacons, pos) = entry.unwrap();
        for b in global_beacons {
            beacons.insert(b);
        }
        scanner_positions.push(pos);
    }

    (beacons, scanner_positions)
}

pub fn process_part1(input: &str) -> usize {
    let (beacons, _) = assemble_map(input);
    beacons.len()
}

pub fn manhattan_distance(a: Point, b: Point) -> i32 {
    (a[0] - b[0]).abs() + (a[1] - b[1]).abs() + (a[2] - b[2]).abs()
}

pub fn process_part2(input: &str) -> i32 {
    let (_, scanner_positions) = assemble_map(input);
    let mut max_dist: i32 = 0;

    for i in 0..scanner_positions.len() {
        for j in (i + 1)..scanner_positions.len() {
            let dist = manhattan_distance(scanner_positions[i], scanner_positions[j]);
            if dist > max_dist {
                max_dist = dist;
            }
        }
    }

    max_dist
}

#[cfg(test)]
mod tests {
    use super::*;

    const INPUT: &str = "--- scanner 0 ---
404,-588,-901
528,-643,409
-838,591,734
390,-675,-793
-537,-823,-458
-485,-357,347
-345,-311,381
-661,-816,-575
-876,649,763
-618,-824,-621
553,345,-567
474,580,667
-447,-329,318
-584,868,-557
544,-627,-890
564,392,-477
455,729,728
-892,524,684
-689,845,-530
423,-701,434
7,-33,-71
630,319,-379
443,580,662
-789,900,-551
459,-707,401

--- scanner 1 ---
686,422,578
605,423,415
515,917,-361
-336,658,858
95,138,22
-476,619,847
-340,-569,-846
567,-361,727
-460,603,-452
669,-402,600
729,430,532
-500,-761,534
-322,571,750
-466,-666,-811
-429,-592,574
-355,545,-477
703,-491,-529
-328,-685,520
413,935,-424
-391,539,-444
586,-435,557
-364,-763,-893
807,-499,-711
755,-354,-619
553,889,-390

--- scanner 2 ---
649,640,665
682,-795,504
-784,533,-524
-644,584,-595
-588,-843,648
-30,6,44
-674,560,763
500,723,-460
609,671,-379
-555,-800,653
-675,-892,-343
697,-426,-610
578,704,681
493,664,-388
-671,-858,530
-667,343,800
571,-461,-707
-138,-166,112
-889,563,-600
646,-828,498
640,759,510
-630,509,768
-681,-892,-333
673,-379,-804
-742,-814,-386
577,-820,562

--- scanner 3 ---
-589,542,597
605,-692,669
-500,565,-823
-660,373,557
-458,-679,-417
-488,449,543
-626,468,-788
338,-750,-386
528,-832,-391
562,-778,733
-938,-730,414
543,643,-506
-524,371,-870
407,773,750
-104,29,83
378,-903,-323
-778,-728,485
426,699,580
-438,-605,-362
-469,-447,-387
509,732,623
647,635,-688
-868,-804,481
614,-800,639
595,780,-596

--- scanner 4 ---
727,592,562
-293,-554,779
441,611,-461
-714,465,-776
-743,427,-804
-660,-479,-426
832,-632,460
927,-485,-438
408,393,-506
466,436,-512
110,16,151
-258,-428,682
-393,719,612
-211,-452,876
808,-476,-593
-575,615,604
-485,667,467
-680,325,-822
-627,-443,-432
872,-547,-609
833,512,582
807,604,487
839,-516,451
891,-625,532
-652,-548,-490
30,-46,-14";

    fn cross(a: Point, b: Point) -> Point {
        [
            a[1] * b[2] - a[2] * b[1],
            a[2] * b[0] - a[0] * b[2],
            a[0] * b[1] - a[1] * b[0],
        ]
    }

    #[test]
    fn rotation_examples() {
        let mut seen: HashSet<Point> = HashSet::new();
        for r in 0..24 {
            seen.insert(rotate([1, 2, 3], r));
            let ex = rotate([1, 0, 0], r);
            let ey = rotate([0, 1, 0], r);
            let ez = rotate([0, 0, 1], r);
            assert_eq!(cross(ex, ey), ez, "Rotation {} is not right-handed", r);
        }
        assert_eq!(seen.len(), 24);

        let orientation_sample = "--- scanner 0 ---
-1,-1,1
-2,-2,2
-3,-3,3
-2,-3,1
5,6,-4
8,0,7

--- scanner 0 ---
1,-1,1
2,-2,2
3,-3,3
2,-1,3
-5,4,-6
-8,-7,0

--- scanner 0 ---
-1,-1,-1
-2,-2,-2
-3,-3,-3
-1,-3,-2
4,6,5
-7,0,8

--- scanner 0 ---
1,1,-1
2,2,-2
3,3,-3
1,3,-2
-4,-6,5
7,0,8

--- scanner 0 ---
1,1,1
2,2,2
3,3,3
3,1,2
-6,-4,-5
0,7,-8";

        let views = parse_scanners(orientation_sample);
        assert_eq!(views.len(), 5);
        for other in &views[1..] {
            let matches_some_rot = (0..24).any(|r| {
                let mut rotated: Vec<Point> = other.iter().map(|&p| rotate(p, r)).collect();
                rotated.sort_unstable();
                rotated == views[0]
            });
            assert!(matches_some_rot);
        }
    }

    #[test]
    fn part1_example() {
        let (beacons, scanner_positions) = assemble_map(INPUT);
        assert_eq!(
            scanner_positions,
            vec![
                [0, 0, 0],
                [68, -1246, -43],
                [1105, -1205, 1229],
                [-92, -2380, -20],
                [-20, -1133, 1061],
            ]
        );
        assert_eq!(beacons.len(), 79);
        assert_eq!(process_part1(INPUT), 79);
    }

    #[test]
    fn part2_example() {
        assert_eq!(
            manhattan_distance([1105, -1205, 1229], [-92, -2380, -20]),
            3621
        );
        let result = process_part2(INPUT);
        assert_eq!(result, 3621);
    }
}
