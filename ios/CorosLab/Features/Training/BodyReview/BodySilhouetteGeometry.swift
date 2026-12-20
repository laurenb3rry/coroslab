import CoreGraphics
import CorosLabCore
import SwiftUI

// MARK: - Canonical Anatomical Pad Geometry Descriptor

public struct BodyPadSpec: Identifiable, Sendable {
    public var id: String { regionId }
    public let regionId: String
    public let baseGroup: String
    public let bodySide: BodySide
    public let lateralSide: BodyLateralSide
    public let displayName: String
    public let shortLabel: String
    /// Normalized anchor point inside `[0...1] x [0...1]` silhouette frame.
    public let centerNormalized: CGPoint
    /// Normalized bounding path builder in `[0...1] x [0...1]`.
    private let pathBuilder: @Sendable () -> Path

    public init(
        regionId: String,
        baseGroup: String,
        bodySide: BodySide,
        lateralSide: BodyLateralSide,
        displayName: String,
        shortLabel: String,
        centerNormalized: CGPoint,
        pathBuilder: @escaping @Sendable () -> Path
    ) {
        self.regionId = regionId
        self.baseGroup = baseGroup
        self.bodySide = bodySide
        self.lateralSide = lateralSide
        self.displayName = displayName
        self.shortLabel = shortLabel
        self.centerNormalized = centerNormalized
        self.pathBuilder = pathBuilder
    }

    public func path(in frame: CGRect) -> Path {
        BodySilhouetteGeometry.transformNormalizedPath(pathBuilder(), into: frame)
    }

    public func center(in frame: CGRect) -> CGPoint {
        CGPoint(
            x: frame.minX + centerNormalized.x * frame.width,
            y: frame.minY + centerNormalized.y * frame.height
        )
    }

    public var sidedLabel: String {
        switch lateralSide {
        case .left: return "L \(shortLabel)"
        case .right: return "R \(shortLabel)"
        case .center: return shortLabel
        }
    }

    public var fullSidedDisplayName: String {
        switch lateralSide {
        case .left: return "Left \(displayName)"
        case .right: return "Right \(displayName)"
        case .center: return displayName
        }
    }
}

// MARK: - Anatomical Silhouette & 33-Pad Vector Geometry Engine

public enum BodySilhouetteGeometry {
    /// Width-to-height ratio of a single anatomical figure frame (`0.48 : 1.0`).
    public static let aspectRatio: CGFloat = 0.48

    /// Computes an aspect-fitted drawing frame centered inside `containerSize`.
    public static func figureRect(in containerSize: CGSize) -> CGRect {
        guard containerSize.width > 1, containerSize.height > 1 else { return .zero }
        let targetW = min(containerSize.width, containerSize.height * aspectRatio)
        let targetH = targetW / aspectRatio
        let originX = (containerSize.width - targetW) * 0.5
        let originY = (containerSize.height - targetH) * 0.5
        return CGRect(x: originX, y: originY, width: targetW, height: targetH)
    }

    /// Maps normalized `[0...1] x [0...1]` path coordinates into the target `CGRect`.
    public static func transformNormalizedPath(_ normalized: Path, into frame: CGRect) -> Path {
        var transform = CGAffineTransform(translationX: frame.minX, y: frame.minY)
        transform = transform.scaledBy(x: frame.width, y: frame.height)
        return normalized.applying(transform)
    }

    /// Returns all pads for the given side (`17` Front, `16` Back = `33` canonical pads).
    public static func pads(for side: BodySide) -> [BodyPadSpec] {
        switch side {
        case .front: return frontPads
        case .back: return backPads
        }
    }

    public static func pad(for regionId: String) -> BodyPadSpec? {
        padById[regionId]
    }

    /// Hit-tests a tap point in container coordinates against the active side's pads:
    /// 1. Exact `path.contains(point)` check first.
    /// 2. Fallback to nearest pad center within `fallbackRadius` (`24pt` default) so small pads tap effortlessly.
    public static func hitTest(
        point: CGPoint,
        side: BodySide,
        in figureFrame: CGRect,
        fallbackRadius: CGFloat = 24.0
    ) -> BodyPadSpec? {
        let sidePads = pads(for: side)
        for pad in sidePads {
            if pad.path(in: figureFrame).contains(point) {
                return pad
            }
        }
        var bestPad: BodyPadSpec?
        var bestDist = fallbackRadius
        for pad in sidePads {
            let center = pad.center(in: figureFrame)
            let dist = hypot(point.x - center.x, point.y - center.y)
            if dist <= bestDist {
                bestDist = dist
                bestPad = pad
            }
        }
        return bestPad
    }

    // MARK: - Continuous Symmetrical Human Silhouette Path (Front & Back)

    /// Returns the continuous athletic human outline path mapped to `frame`.
    public static func silhouettePath(for side: BodySide, in frame: CGRect) -> Path {
        transformNormalizedPath(normalizedSilhouettePath(for: side), into: frame)
    }

    /// Subtle internal anatomical reference contours (neck collar / spine line / abdominal etchings)
    /// rendered quietly beneath the interactive pads to elevate sculptural realism.
    public static func accentContourPaths(for side: BodySide, in frame: CGRect) -> [Path] {
        normalizedAccentContours(for: side).map { transformNormalizedPath($0, into: frame) }
    }

    private static func normalizedSilhouettePath(for side: BodySide) -> Path {
        // Right half (x <= 0.50 on viewer-left) is defined analytically and mirrored cleanly
        // across x = 0.50 so both sides exhibit exact anatomical symmetry.
        let isFront = (side == .front)
        var path = Path()

        // Crown of head (top center)
        path.move(to: CGPoint(x: 0.500, y: 0.022))

        // --- VIEWER-LEFT HALF (descending crown -> left foot -> crotch center) ---
        // Cranium & temple to gently tapered jaw
        path.addCurve(
            to: CGPoint(x: 0.406, y: 0.080),
            control1: CGPoint(x: 0.440, y: 0.022),
            control2: CGPoint(x: 0.404, y: 0.046)
        )
        path.addCurve(
            to: CGPoint(x: 0.442, y: 0.140),
            control1: CGPoint(x: 0.408, y: 0.110),
            control2: CGPoint(x: 0.422, y: 0.132)
        )

        // Smooth neck flaring into athletic trapezius & rounded deltoid shoulder cap
        path.addCurve(
            to: CGPoint(x: 0.426, y: 0.174),
            control1: CGPoint(x: 0.440, y: 0.154),
            control2: CGPoint(x: 0.436, y: 0.166)
        )
        path.addCurve(
            to: CGPoint(x: 0.244, y: 0.204),
            control1: CGPoint(x: 0.378, y: 0.184),
            control2: CGPoint(x: 0.296, y: 0.184)
        )

        // Fuller athletic outer deltoid -> upper arm -> elbow -> forearm -> wrist
        path.addCurve(
            to: CGPoint(x: 0.184, y: 0.290),
            control1: CGPoint(x: 0.202, y: 0.218),
            control2: CGPoint(x: 0.194, y: 0.254)
        )
        path.addCurve(
            to: CGPoint(x: 0.158, y: 0.364),
            control1: CGPoint(x: 0.174, y: 0.320),
            control2: CGPoint(x: 0.168, y: 0.342)
        )
        path.addCurve(
            to: CGPoint(x: 0.100, y: 0.478),
            control1: CGPoint(x: 0.130, y: 0.402),
            control2: CGPoint(x: 0.112, y: 0.444)
        )

        // Stylized graceful hand & thumb contour
        path.addCurve(
            to: CGPoint(x: 0.064, y: 0.526),
            control1: CGPoint(x: 0.084, y: 0.496),
            control2: CGPoint(x: 0.066, y: 0.508)
        )
        path.addCurve(
            to: CGPoint(x: 0.094, y: 0.570),
            control1: CGPoint(x: 0.062, y: 0.548),
            control2: CGPoint(x: 0.076, y: 0.570)
        )
        path.addCurve(
            to: CGPoint(x: 0.130, y: 0.548),
            control1: CGPoint(x: 0.112, y: 0.570),
            control2: CGPoint(x: 0.124, y: 0.560)
        )
        path.addCurve(
            to: CGPoint(x: 0.156, y: 0.532),
            control1: CGPoint(x: 0.140, y: 0.544),
            control2: CGPoint(x: 0.158, y: 0.544)
        )
        path.addCurve(
            to: CGPoint(x: 0.154, y: 0.482),
            control1: CGPoint(x: 0.156, y: 0.516),
            control2: CGPoint(x: 0.150, y: 0.498)
        )

        // Inner forearm & inner bicep up to armpit
        path.addCurve(
            to: CGPoint(x: 0.236, y: 0.364),
            control1: CGPoint(x: 0.180, y: 0.442),
            control2: CGPoint(x: 0.218, y: 0.398)
        )
        path.addCurve(
            to: CGPoint(x: 0.286, y: 0.270),
            control1: CGPoint(x: 0.256, y: 0.328),
            control2: CGPoint(x: 0.272, y: 0.292)
        )

        // Ribcage -> athletic waist -> iliac/hip curve
        let waistX: CGFloat = isFront ? 0.312 : 0.308
        path.addCurve(
            to: CGPoint(x: waistX, y: 0.402),
            control1: CGPoint(x: 0.288, y: 0.320),
            control2: CGPoint(x: 0.310, y: 0.366)
        )
        path.addCurve(
            to: CGPoint(x: 0.274, y: 0.514),
            control1: CGPoint(x: 0.310, y: 0.438),
            control2: CGPoint(x: 0.274, y: 0.470)
        )

        // Outer thigh sweep -> outer knee -> outer calf -> outer ankle
        path.addCurve(
            to: CGPoint(x: 0.314, y: 0.694),
            control1: CGPoint(x: 0.274, y: 0.580),
            control2: CGPoint(x: 0.298, y: 0.648)
        )
        path.addCurve(
            to: CGPoint(x: 0.296, y: 0.788),
            control1: CGPoint(x: 0.318, y: 0.722),
            control2: CGPoint(x: 0.294, y: 0.752)
        )
        path.addCurve(
            to: CGPoint(x: 0.332, y: 0.916),
            control1: CGPoint(x: 0.298, y: 0.836),
            control2: CGPoint(x: 0.328, y: 0.880)
        )

        // Clean subtle outward-angled athletic foot contour
        path.addCurve(
            to: CGPoint(x: 0.292, y: 0.964),
            control1: CGPoint(x: 0.322, y: 0.936),
            control2: CGPoint(x: 0.292, y: 0.948)
        )
        path.addCurve(
            to: CGPoint(x: 0.394, y: 0.978),
            control1: CGPoint(x: 0.296, y: 0.980),
            control2: CGPoint(x: 0.364, y: 0.982)
        )
        path.addCurve(
            to: CGPoint(x: 0.388, y: 0.916),
            control1: CGPoint(x: 0.412, y: 0.968),
            control2: CGPoint(x: 0.396, y: 0.938)
        )

        // Inner calf -> inner knee -> inner thigh -> pelvis arch
        path.addCurve(
            to: CGPoint(x: 0.412, y: 0.798),
            control1: CGPoint(x: 0.394, y: 0.878),
            control2: CGPoint(x: 0.416, y: 0.838)
        )
        path.addCurve(
            to: CGPoint(x: 0.404, y: 0.698),
            control1: CGPoint(x: 0.410, y: 0.758),
            control2: CGPoint(x: 0.398, y: 0.724)
        )
        path.addCurve(
            to: CGPoint(x: 0.468, y: 0.526),
            control1: CGPoint(x: 0.418, y: 0.642),
            control2: CGPoint(x: 0.448, y: 0.568)
        )
        path.addCurve(
            to: CGPoint(x: 0.500, y: 0.514),
            control1: CGPoint(x: 0.478, y: 0.516),
            control2: CGPoint(x: 0.488, y: 0.514)
        )

        // --- VIEWER-RIGHT HALF (exact mirror ascending pelvis -> right foot -> crown) ---
        path.addCurve(
            to: CGPoint(x: 0.532, y: 0.526),
            control1: CGPoint(x: 0.512, y: 0.514),
            control2: CGPoint(x: 0.522, y: 0.516)
        )
        path.addCurve(
            to: CGPoint(x: 0.596, y: 0.698),
            control1: CGPoint(x: 0.552, y: 0.568),
            control2: CGPoint(x: 0.582, y: 0.642)
        )
        path.addCurve(
            to: CGPoint(x: 0.588, y: 0.798),
            control1: CGPoint(x: 0.602, y: 0.724),
            control2: CGPoint(x: 0.590, y: 0.758)
        )
        path.addCurve(
            to: CGPoint(x: 0.612, y: 0.916),
            control1: CGPoint(x: 0.584, y: 0.838),
            control2: CGPoint(x: 0.606, y: 0.878)
        )

        // Right foot
        path.addCurve(
            to: CGPoint(x: 0.606, y: 0.978),
            control1: CGPoint(x: 0.604, y: 0.938),
            control2: CGPoint(x: 0.588, y: 0.968)
        )
        path.addCurve(
            to: CGPoint(x: 0.708, y: 0.964),
            control1: CGPoint(x: 0.636, y: 0.982),
            control2: CGPoint(x: 0.704, y: 0.980)
        )
        path.addCurve(
            to: CGPoint(x: 0.668, y: 0.916),
            control1: CGPoint(x: 0.708, y: 0.948),
            control2: CGPoint(x: 0.678, y: 0.936)
        )

        // Outer right ankle -> calf -> knee -> hip -> waist -> armpit
        path.addCurve(
            to: CGPoint(x: 0.704, y: 0.788),
            control1: CGPoint(x: 0.672, y: 0.880),
            control2: CGPoint(x: 0.702, y: 0.836)
        )
        path.addCurve(
            to: CGPoint(x: 0.686, y: 0.694),
            control1: CGPoint(x: 0.706, y: 0.752),
            control2: CGPoint(x: 0.682, y: 0.722)
        )
        path.addCurve(
            to: CGPoint(x: 0.726, y: 0.514),
            control1: CGPoint(x: 0.702, y: 0.648),
            control2: CGPoint(x: 0.726, y: 0.580)
        )
        path.addCurve(
            to: CGPoint(x: 1.0 - waistX, y: 0.402),
            control1: CGPoint(x: 0.726, y: 0.470),
            control2: CGPoint(x: 0.690, y: 0.438)
        )
        path.addCurve(
            to: CGPoint(x: 0.714, y: 0.270),
            control1: CGPoint(x: 0.690, y: 0.366),
            control2: CGPoint(x: 0.712, y: 0.320)
        )

        // Right arm inner -> hand -> outer -> shoulder
        path.addCurve(
            to: CGPoint(x: 0.764, y: 0.364),
            control1: CGPoint(x: 0.728, y: 0.292),
            control2: CGPoint(x: 0.744, y: 0.328)
        )
        path.addCurve(
            to: CGPoint(x: 0.846, y: 0.482),
            control1: CGPoint(x: 0.782, y: 0.398),
            control2: CGPoint(x: 0.820, y: 0.442)
        )
        path.addCurve(
            to: CGPoint(x: 0.844, y: 0.532),
            control1: CGPoint(x: 0.850, y: 0.498),
            control2: CGPoint(x: 0.844, y: 0.516)
        )
        path.addCurve(
            to: CGPoint(x: 0.870, y: 0.548),
            control1: CGPoint(x: 0.842, y: 0.544),
            control2: CGPoint(x: 0.860, y: 0.544)
        )
        path.addCurve(
            to: CGPoint(x: 0.906, y: 0.570),
            control1: CGPoint(x: 0.876, y: 0.560),
            control2: CGPoint(x: 0.888, y: 0.570)
        )
        path.addCurve(
            to: CGPoint(x: 0.936, y: 0.526),
            control1: CGPoint(x: 0.924, y: 0.570),
            control2: CGPoint(x: 0.938, y: 0.548)
        )
        path.addCurve(
            to: CGPoint(x: 0.900, y: 0.478),
            control1: CGPoint(x: 0.934, y: 0.508),
            control2: CGPoint(x: 0.916, y: 0.496)
        )
        path.addCurve(
            to: CGPoint(x: 0.842, y: 0.364),
            control1: CGPoint(x: 0.888, y: 0.444),
            control2: CGPoint(x: 0.870, y: 0.402)
        )
        path.addCurve(
            to: CGPoint(x: 0.816, y: 0.290),
            control1: CGPoint(x: 0.832, y: 0.342),
            control2: CGPoint(x: 0.826, y: 0.320)
        )
        path.addCurve(
            to: CGPoint(x: 0.756, y: 0.204),
            control1: CGPoint(x: 0.806, y: 0.254),
            control2: CGPoint(x: 0.798, y: 0.218)
        )

        // Right shoulder -> neck -> jaw -> crown
        path.addCurve(
            to: CGPoint(x: 0.574, y: 0.174),
            control1: CGPoint(x: 0.704, y: 0.184),
            control2: CGPoint(x: 0.622, y: 0.184)
        )
        path.addCurve(
            to: CGPoint(x: 0.558, y: 0.140),
            control1: CGPoint(x: 0.564, y: 0.166),
            control2: CGPoint(x: 0.560, y: 0.154)
        )
        path.addCurve(
            to: CGPoint(x: 0.594, y: 0.080),
            control1: CGPoint(x: 0.578, y: 0.132),
            control2: CGPoint(x: 0.592, y: 0.110)
        )
        path.addCurve(
            to: CGPoint(x: 0.500, y: 0.022),
            control1: CGPoint(x: 0.596, y: 0.046),
            control2: CGPoint(x: 0.560, y: 0.022)
        )

        path.closeSubpath()
        return path
    }

    private static func normalizedAccentContours(for side: BodySide) -> [Path] {
        switch side {
        case .front:
            var chinShadow = Path()
            chinShadow.move(to: CGPoint(x: 0.436, y: 0.144))
            chinShadow.addQuadCurve(to: CGPoint(x: 0.564, y: 0.144), control: CGPoint(x: 0.500, y: 0.158))

            var collarL = Path()
            collarL.move(to: CGPoint(x: 0.360, y: 0.204))
            collarL.addQuadCurve(to: CGPoint(x: 0.486, y: 0.208), control: CGPoint(x: 0.425, y: 0.214))

            var collarR = Path()
            collarR.move(to: CGPoint(x: 0.640, y: 0.204))
            collarR.addQuadCurve(to: CGPoint(x: 0.514, y: 0.208), control: CGPoint(x: 0.575, y: 0.214))

            var abMidline = Path()
            abMidline.move(to: CGPoint(x: 0.500, y: 0.332))
            abMidline.addLine(to: CGPoint(x: 0.500, y: 0.448))

            return [chinShadow, collarL, collarR, abMidline]

        case .back:
            var occiput = Path()
            occiput.move(to: CGPoint(x: 0.438, y: 0.144))
            occiput.addQuadCurve(to: CGPoint(x: 0.562, y: 0.144), control: CGPoint(x: 0.500, y: 0.152))

            var spine = Path()
            spine.move(to: CGPoint(x: 0.500, y: 0.248))
            spine.addLine(to: CGPoint(x: 0.500, y: 0.456))

            return [occiput, spine]
        }
    }

    // MARK: - Mirror & Smooth Organic Polygon Helpers

    private static func mirrored(_ p: CGPoint) -> CGPoint {
        CGPoint(x: 1.0 - p.x, y: p.y)
    }

    private static func mirrorPathHorizontally(_ path: Path) -> Path {
        let transform = CGAffineTransform(translationX: 1.0, y: 0.0).scaledBy(x: -1.0, y: 1.0)
        return path.applying(transform)
    }

    /// Builds a closed C1-smooth organic loop through ordered control points using quadratic midpoints.
    private static func smoothOrganicLoop(_ points: [CGPoint]) -> Path {
        guard points.count >= 3 else { return Path() }
        var path = Path()
        let count = points.count
        let firstMid = CGPoint(
            x: (points[count - 1].x + points[0].x) * 0.5,
            y: (points[count - 1].y + points[0].y) * 0.5
        )
        path.move(to: firstMid)
        for i in 0..<count {
            let curr = points[i]
            let next = points[(i + 1) % count]
            let mid = CGPoint(x: (curr.x + next.x) * 0.5, y: (curr.y + next.y) * 0.5)
            path.addQuadCurve(to: mid, control: curr)
        }
        path.closeSubpath()
        return path
    }

    // MARK: - Canonical 17 Front Pads (Anterior View: Viewer-Left = Right, Viewer-Right = Left)

    public static let frontPads: [BodyPadSpec] = {
        var list: [BodyPadSpec] = []

        func addPair(
            baseIdPrefix: String,
            baseGroup: String,
            displayName: String,
            shortLabel: String,
            viewerLeftCenter: CGPoint,
            viewerLeftPoints: [CGPoint]
        ) {
            // Anatomical anterior view: viewer-left is athlete's RIGHT (`_r`), viewer-right is athlete's LEFT (`_l`)
            let rightPathBuilder: @Sendable () -> Path = {
                smoothOrganicLoop(viewerLeftPoints)
            }
            let leftPathBuilder: @Sendable () -> Path = {
                mirrorPathHorizontally(smoothOrganicLoop(viewerLeftPoints))
            }

            list.append(
                BodyPadSpec(
                    regionId: "\(baseIdPrefix)_r",
                    baseGroup: baseGroup,
                    bodySide: .front,
                    lateralSide: .right,
                    displayName: displayName,
                    shortLabel: shortLabel,
                    centerNormalized: viewerLeftCenter,
                    pathBuilder: rightPathBuilder
                )
            )
            list.append(
                BodyPadSpec(
                    regionId: "\(baseIdPrefix)_l",
                    baseGroup: baseGroup,
                    bodySide: .front,
                    lateralSide: .left,
                    displayName: displayName,
                    shortLabel: shortLabel,
                    centerNormalized: mirrored(viewerLeftCenter),
                    pathBuilder: leftPathBuilder
                )
            )
        }

        // 1. Front Shoulder (deltoid crescent hugging outer shoulder curve)
        addPair(
            baseIdPrefix: "front_shoulder",
            baseGroup: "front_shoulder",
            displayName: "Front Shoulder",
            shortLabel: "F. SHOULDER",
            viewerLeftCenter: CGPoint(x: 0.264, y: 0.232),
            viewerLeftPoints: [
                CGPoint(x: 0.264, y: 0.204),
                CGPoint(x: 0.338, y: 0.204),
                CGPoint(x: 0.312, y: 0.224),
                CGPoint(x: 0.260, y: 0.256),
                CGPoint(x: 0.206, y: 0.268),
                CGPoint(x: 0.214, y: 0.226),
            ]
        )

        // 2. Chest (sculpted athletic pectoral pad)
        addPair(
            baseIdPrefix: "front_chest",
            baseGroup: "chest",
            displayName: "Chest",
            shortLabel: "CHEST",
            viewerLeftCenter: CGPoint(x: 0.408, y: 0.264),
            viewerLeftPoints: [
                CGPoint(x: 0.338, y: 0.226),
                CGPoint(x: 0.484, y: 0.222),
                CGPoint(x: 0.486, y: 0.284),
                CGPoint(x: 0.464, y: 0.304),
                CGPoint(x: 0.336, y: 0.300),
                CGPoint(x: 0.310, y: 0.266),
            ]
        )

        // 3. Front Arm (bicep & anterior forearm contour inside broader athletic arm)
        addPair(
            baseIdPrefix: "front_arm",
            baseGroup: "front_arm",
            displayName: "Bicep / Forearm",
            shortLabel: "ARM",
            viewerLeftCenter: CGPoint(x: 0.190, y: 0.372),
            viewerLeftPoints: [
                CGPoint(x: 0.204, y: 0.280),
                CGPoint(x: 0.258, y: 0.286),
                CGPoint(x: 0.236, y: 0.354),
                CGPoint(x: 0.194, y: 0.418),
                CGPoint(x: 0.150, y: 0.468),
                CGPoint(x: 0.118, y: 0.462),
                CGPoint(x: 0.150, y: 0.398),
                CGPoint(x: 0.178, y: 0.336),
            ]
        )

        // 4. Core / Abs (center sculpted abdominal shield)
        list.append(
            BodyPadSpec(
                regionId: "front_core",
                baseGroup: "core",
                bodySide: .front,
                lateralSide: .center,
                displayName: "Core / Abs",
                shortLabel: "CORE",
                centerNormalized: CGPoint(x: 0.500, y: 0.388),
                pathBuilder: {
                    smoothOrganicLoop([
                        CGPoint(x: 0.352, y: 0.328),
                        CGPoint(x: 0.500, y: 0.324),
                        CGPoint(x: 0.648, y: 0.328),
                        CGPoint(x: 0.646, y: 0.398),
                        CGPoint(x: 0.618, y: 0.452),
                        CGPoint(x: 0.500, y: 0.458),
                        CGPoint(x: 0.382, y: 0.452),
                        CGPoint(x: 0.354, y: 0.398),
                    ])
                }
            )
        )

        // 5. Hip Flexor / Groin (oblique pelvic curve)
        addPair(
            baseIdPrefix: "front_hip_flexor",
            baseGroup: "hip_flexor",
            displayName: "Hip Flexor / Groin",
            shortLabel: "HIP FLEXOR",
            viewerLeftCenter: CGPoint(x: 0.386, y: 0.494),
            viewerLeftPoints: [
                CGPoint(x: 0.312, y: 0.466),
                CGPoint(x: 0.386, y: 0.466),
                CGPoint(x: 0.470, y: 0.496),
                CGPoint(x: 0.452, y: 0.524),
                CGPoint(x: 0.362, y: 0.520),
                CGPoint(x: 0.300, y: 0.496),
            ]
        )

        // 6. Quad (sculpted anterior thigh teardrop with clean inner-thigh clearance)
        addPair(
            baseIdPrefix: "front_quad",
            baseGroup: "quad",
            displayName: "Quad",
            shortLabel: "QUAD",
            viewerLeftCenter: CGPoint(x: 0.358, y: 0.602),
            viewerLeftPoints: [
                CGPoint(x: 0.304, y: 0.538),
                CGPoint(x: 0.412, y: 0.542),
                CGPoint(x: 0.416, y: 0.606),
                CGPoint(x: 0.392, y: 0.666),
                CGPoint(x: 0.336, y: 0.666),
                CGPoint(x: 0.298, y: 0.602),
            ]
        )

        // 7. Knee (rounded patellar shield)
        addPair(
            baseIdPrefix: "front_knee",
            baseGroup: "knee",
            displayName: "Knee",
            shortLabel: "KNEE",
            viewerLeftCenter: CGPoint(x: 0.362, y: 0.706),
            viewerLeftPoints: [
                CGPoint(x: 0.334, y: 0.680),
                CGPoint(x: 0.390, y: 0.680),
                CGPoint(x: 0.400, y: 0.708),
                CGPoint(x: 0.386, y: 0.734),
                CGPoint(x: 0.338, y: 0.734),
                CGPoint(x: 0.324, y: 0.708),
            ]
        )

        // 8. Shin (anterior tibialis lower-leg pad)
        addPair(
            baseIdPrefix: "front_shin",
            baseGroup: "shin",
            displayName: "Shin",
            shortLabel: "SHIN",
            viewerLeftCenter: CGPoint(x: 0.358, y: 0.818),
            viewerLeftPoints: [
                CGPoint(x: 0.326, y: 0.750),
                CGPoint(x: 0.390, y: 0.750),
                CGPoint(x: 0.398, y: 0.816),
                CGPoint(x: 0.382, y: 0.888),
                CGPoint(x: 0.340, y: 0.888),
                CGPoint(x: 0.318, y: 0.814),
            ]
        )

        // 9. Ankle / Foot
        addPair(
            baseIdPrefix: "front_ankle_foot",
            baseGroup: "ankle_foot",
            displayName: "Ankle / Foot",
            shortLabel: "ANKLE / FOOT",
            viewerLeftCenter: CGPoint(x: 0.358, y: 0.938),
            viewerLeftPoints: [
                CGPoint(x: 0.338, y: 0.902),
                CGPoint(x: 0.382, y: 0.902),
                CGPoint(x: 0.394, y: 0.946),
                CGPoint(x: 0.382, y: 0.968),
                CGPoint(x: 0.326, y: 0.966),
                CGPoint(x: 0.324, y: 0.940),
            ]
        )

        return list
    }()

    // MARK: - Canonical 16 Back Pads (Posterior View: Viewer-Left = Left, Viewer-Right = Right)

    public static let backPads: [BodyPadSpec] = {
        var list: [BodyPadSpec] = []

        func addPair(
            baseIdPrefix: String,
            baseGroup: String,
            displayName: String,
            shortLabel: String,
            viewerLeftCenter: CGPoint,
            viewerLeftPoints: [CGPoint]
        ) {
            // Posterior view (facing away): viewer-left is athlete's LEFT (`_l`), viewer-right is athlete's RIGHT (`_r`)
            let leftPathBuilder: @Sendable () -> Path = {
                smoothOrganicLoop(viewerLeftPoints)
            }
            let rightPathBuilder: @Sendable () -> Path = {
                mirrorPathHorizontally(smoothOrganicLoop(viewerLeftPoints))
            }

            list.append(
                BodyPadSpec(
                    regionId: "\(baseIdPrefix)_l",
                    baseGroup: baseGroup,
                    bodySide: .back,
                    lateralSide: .left,
                    displayName: displayName,
                    shortLabel: shortLabel,
                    centerNormalized: viewerLeftCenter,
                    pathBuilder: leftPathBuilder
                )
            )
            list.append(
                BodyPadSpec(
                    regionId: "\(baseIdPrefix)_r",
                    baseGroup: baseGroup,
                    bodySide: .back,
                    lateralSide: .right,
                    displayName: displayName,
                    shortLabel: shortLabel,
                    centerNormalized: mirrored(viewerLeftCenter),
                    pathBuilder: rightPathBuilder
                )
            )
        }

        // 1. Neck / Upper Traps (center diamond hood resting cleanly below neck crease)
        list.append(
            BodyPadSpec(
                regionId: "back_neck_traps",
                baseGroup: "neck_traps",
                bodySide: .back,
                lateralSide: .center,
                displayName: "Neck / Upper Traps",
                shortLabel: "NECK / TRAPS",
                centerNormalized: CGPoint(x: 0.500, y: 0.210),
                pathBuilder: {
                    smoothOrganicLoop([
                        CGPoint(x: 0.454, y: 0.172),
                        CGPoint(x: 0.546, y: 0.172),
                        CGPoint(x: 0.626, y: 0.206),
                        CGPoint(x: 0.578, y: 0.238),
                        CGPoint(x: 0.500, y: 0.246),
                        CGPoint(x: 0.422, y: 0.238),
                        CGPoint(x: 0.374, y: 0.206),
                    ])
                }
            )
        )

        // 2. Rear Shoulder / Scapula (deltoid crescent hugging outer shoulder curve)
        addPair(
            baseIdPrefix: "back_shoulder",
            baseGroup: "rear_shoulder",
            displayName: "Rear Shoulder / Scapula",
            shortLabel: "R. SHOULDER",
            viewerLeftCenter: CGPoint(x: 0.270, y: 0.236),
            viewerLeftPoints: [
                CGPoint(x: 0.266, y: 0.204),
                CGPoint(x: 0.346, y: 0.206),
                CGPoint(x: 0.324, y: 0.238),
                CGPoint(x: 0.266, y: 0.268),
                CGPoint(x: 0.208, y: 0.270),
                CGPoint(x: 0.216, y: 0.228),
            ]
        )

        // 3. Lats / Mid-Back (sculpted V-taper wings flanking spine)
        addPair(
            baseIdPrefix: "back_lat_mid",
            baseGroup: "lat_mid_back",
            displayName: "Lats / Mid-Back",
            shortLabel: "LATS / BACK",
            viewerLeftCenter: CGPoint(x: 0.392, y: 0.320),
            viewerLeftPoints: [
                CGPoint(x: 0.354, y: 0.256),
                CGPoint(x: 0.484, y: 0.258),
                CGPoint(x: 0.484, y: 0.378),
                CGPoint(x: 0.342, y: 0.382),
                CGPoint(x: 0.304, y: 0.322),
                CGPoint(x: 0.312, y: 0.274),
            ]
        )

        // 4. Tricep / Forearm (back arm contour inside broader athletic arm)
        addPair(
            baseIdPrefix: "back_arm",
            baseGroup: "back_arm",
            displayName: "Tricep / Forearm",
            shortLabel: "BACK ARM",
            viewerLeftCenter: CGPoint(x: 0.190, y: 0.372),
            viewerLeftPoints: [
                CGPoint(x: 0.204, y: 0.282),
                CGPoint(x: 0.258, y: 0.288),
                CGPoint(x: 0.236, y: 0.354),
                CGPoint(x: 0.194, y: 0.418),
                CGPoint(x: 0.150, y: 0.468),
                CGPoint(x: 0.118, y: 0.462),
                CGPoint(x: 0.150, y: 0.398),
                CGPoint(x: 0.178, y: 0.338),
            ]
        )

        // 5. Lower Back (center lumbar shield)
        list.append(
            BodyPadSpec(
                regionId: "back_lower_back",
                baseGroup: "lower_back",
                bodySide: .back,
                lateralSide: .center,
                displayName: "Lower Back",
                shortLabel: "LOWER BACK",
                centerNormalized: CGPoint(x: 0.500, y: 0.424),
                pathBuilder: {
                    smoothOrganicLoop([
                        CGPoint(x: 0.348, y: 0.394),
                        CGPoint(x: 0.500, y: 0.390),
                        CGPoint(x: 0.652, y: 0.394),
                        CGPoint(x: 0.664, y: 0.430),
                        CGPoint(x: 0.630, y: 0.456),
                        CGPoint(x: 0.500, y: 0.458),
                        CGPoint(x: 0.370, y: 0.456),
                        CGPoint(x: 0.336, y: 0.430),
                    ])
                }
            )
        )

        // 6. Glute / Hip (sculpted rounded organic glute pad sitting cleanly inside pelvis arch)
        addPair(
            baseIdPrefix: "back_glute",
            baseGroup: "glute",
            displayName: "Glute / Hip",
            shortLabel: "GLUTE",
            viewerLeftCenter: CGPoint(x: 0.390, y: 0.508),
            viewerLeftPoints: [
                CGPoint(x: 0.322, y: 0.468),
                CGPoint(x: 0.458, y: 0.468),
                CGPoint(x: 0.484, y: 0.498),
                CGPoint(x: 0.452, y: 0.542),
                CGPoint(x: 0.336, y: 0.546),
                CGPoint(x: 0.294, y: 0.510),
            ]
        )

        // 7. Hamstring (sculpted posterior thigh cleanly nested inside thigh contour)
        addPair(
            baseIdPrefix: "back_hamstring",
            baseGroup: "hamstring",
            displayName: "Hamstring",
            shortLabel: "HAMSTRING",
            viewerLeftCenter: CGPoint(x: 0.356, y: 0.632),
            viewerLeftPoints: [
                CGPoint(x: 0.310, y: 0.570),
                CGPoint(x: 0.414, y: 0.572),
                CGPoint(x: 0.402, y: 0.642),
                CGPoint(x: 0.388, y: 0.696),
                CGPoint(x: 0.332, y: 0.696),
                CGPoint(x: 0.304, y: 0.634),
            ]
        )

        // 8. Calf (sculpted gastroc-soleus teardrop)
        addPair(
            baseIdPrefix: "back_calf",
            baseGroup: "calf",
            displayName: "Calf",
            shortLabel: "CALF",
            viewerLeftCenter: CGPoint(x: 0.356, y: 0.790),
            viewerLeftPoints: [
                CGPoint(x: 0.324, y: 0.726),
                CGPoint(x: 0.388, y: 0.726),
                CGPoint(x: 0.402, y: 0.788),
                CGPoint(x: 0.384, y: 0.858),
                CGPoint(x: 0.336, y: 0.858),
                CGPoint(x: 0.310, y: 0.786),
            ]
        )

        // 9. Achilles / Heel
        addPair(
            baseIdPrefix: "back_achilles_heel",
            baseGroup: "achilles",
            displayName: "Achilles / Heel",
            shortLabel: "ACHILLES",
            viewerLeftCenter: CGPoint(x: 0.362, y: 0.916),
            viewerLeftPoints: [
                CGPoint(x: 0.344, y: 0.870),
                CGPoint(x: 0.380, y: 0.870),
                CGPoint(x: 0.384, y: 0.924),
                CGPoint(x: 0.392, y: 0.958),
                CGPoint(x: 0.334, y: 0.960),
                CGPoint(x: 0.340, y: 0.922),
            ]
        )

        return list
    }()

    public static let allPads: [BodyPadSpec] = frontPads + backPads

    private static let padById: [String: BodyPadSpec] = Dictionary(
        uniqueKeysWithValues: allPads.map { ($0.regionId, $0) }
    )
}

// MARK: - Reusable Pure-OLED Anatomical Figure Canvas (Used on Pages 1, 2, and Dual Page 3)

public struct AnatomicalFigureCanvasView: View {
    public let side: BodySide
    public let selections: [String: Int]
    public let showDotGrid: Bool
    public let showOrientationMarkers: Bool
    public let interactive: Bool
    public let onTapPad: ((BodyPadSpec) -> Void)?
    public let onLongPressPad: ((BodyPadSpec) -> Void)?

    public init(
        side: BodySide,
        selections: [String: Int],
        showDotGrid: Bool = true,
        showOrientationMarkers: Bool = true,
        interactive: Bool = true,
        onTapPad: ((BodyPadSpec) -> Void)? = nil,
        onLongPressPad: ((BodyPadSpec) -> Void)? = nil
    ) {
        self.side = side
        self.selections = selections
        self.showDotGrid = showDotGrid
        self.showOrientationMarkers = showOrientationMarkers
        self.interactive = interactive
        self.onTapPad = onTapPad
        self.onLongPressPad = onLongPressPad
    }

    public var body: some View {
        GeometryReader { geo in
            let figureRect = BodySilhouetteGeometry.figureRect(in: geo.size)
            let pads = BodySilhouetteGeometry.pads(for: side)
            let silhouette = BodySilhouetteGeometry.silhouettePath(for: side, in: figureRect)
            let contours = BodySilhouetteGeometry.accentContourPaths(for: side, in: figureRect)

            ZStack {
                Canvas { context, size in
                    guard size.width > 12, size.height > 12 else { return }

                    if showDotGrid {
                        drawRadialDotGrid(in: &context, size: size)
                    }

                    // 1. Subtle obsidian interior & crisp hairline anatomical silhouette
                    context.fill(silhouette, with: .color(CorosColors.bodySilhouetteFill))

                    // Subtle inner anatomical contour accents
                    for contour in contours {
                        context.stroke(
                            contour,
                            with: .color(CorosColors.bodySilhouetteStroke.opacity(0.45)),
                            style: StrokeStyle(lineWidth: 0.7, lineCap: .round)
                        )
                    }

                    // 2. Render dormant pads first, then luminous glowing active pads on top
                    for pad in pads {
                        let severity = selections[pad.regionId] ?? 0
                        guard severity == 0 else { continue }
                        let padPath = pad.path(in: figureRect)
                        context.fill(padPath, with: .color(CorosColors.bodyPadDormantFill))
                        context.stroke(
                            padPath,
                            with: .color(CorosColors.bodyPadDormantStroke),
                            style: StrokeStyle(lineWidth: 0.65, lineCap: .round, lineJoin: .round)
                        )
                    }

                    for pad in pads {
                        let severity = selections[pad.regionId] ?? 0
                        guard severity > 0 else { continue }
                        let padPath = pad.path(in: figureRect)
                        let bounds = padPath.boundingRect
                        let center = CGPoint(x: bounds.midX, y: bounds.midY)
                        let radius = max(10.0, hypot(bounds.width, bounds.height) * 0.62)

                        let isSharp = (severity >= 2)
                        let coreColor = isSharp ? CorosColors.bodyPadSharpCore : CorosColors.bodyPadSoreCore
                        let edgeColor = isSharp ? CorosColors.bodyPadSharpEdge : CorosColors.bodyPadSoreEdge
                        let strokeColor = isSharp ? CorosColors.bodyPadSharpStroke : CorosColors.bodyPadSoreStroke
                        let glowRadius: CGFloat = isSharp ? 12.0 : 10.0
                        let glowAlpha: Double = isSharp ? 0.44 : 0.34

                        // Soft luminous halo behind selected muscle pad
                        context.drawLayer { layer in
                            layer.addFilter(.blur(radius: glowRadius))
                            layer.fill(padPath, with: .color(edgeColor.opacity(glowAlpha)))
                        }

                        // Rich radial gradient fill honoring warm luminous athletic glow on pure OLED
                        let gradient = Gradient(stops: [
                            .init(color: coreColor, location: 0.0),
                            .init(color: edgeColor, location: 0.85),
                            .init(color: edgeColor.opacity(0.92), location: 1.0),
                        ])
                        context.fill(
                            padPath,
                            with: .radialGradient(
                                gradient,
                                center: center,
                                startRadius: 1.0,
                                endRadius: radius
                            )
                        )

                        context.stroke(
                            padPath,
                            with: .color(strokeColor.opacity(0.90)),
                            style: StrokeStyle(lineWidth: isSharp ? 1.15 : 0.9, lineCap: .round, lineJoin: .round)
                        )
                    }

                    // 3. Outer silhouette hairline stroke on top so contour stays razor-clean
                    context.stroke(
                        silhouette,
                        with: .color(CorosColors.bodySilhouetteStroke),
                        style: StrokeStyle(lineWidth: 1.15, lineCap: .round, lineJoin: .round)
                    )

                    // 4. Whisper-quiet anatomical L / R orientation markers
                    if showOrientationMarkers && figureRect.width >= 110 {
                        let leftMarker = (side == .front) ? "R" : "L"
                        let rightMarker = (side == .front) ? "L" : "R"
                        let markerY = figureRect.minY + figureRect.height * 0.42
                        let leftX = max(12, figureRect.minX - 6)
                        let rightX = min(size.width - 12, figureRect.maxX + 6)
                        context.draw(
                            Text(leftMarker)
                                .font(.system(size: 9, weight: .regular, design: .monospaced))
                                .foregroundStyle(CorosColors.mutedLabel.opacity(0.65)),
                            at: CGPoint(x: leftX, y: markerY),
                            anchor: .center
                        )
                        context.draw(
                            Text(rightMarker)
                                .font(.system(size: 9, weight: .regular, design: .monospaced))
                                .foregroundStyle(CorosColors.mutedLabel.opacity(0.65)),
                            at: CGPoint(x: rightX, y: markerY),
                            anchor: .center
                        )
                    }
                }
                .animation(.spring(response: 0.28, dampingFraction: 0.80), value: selections)
                .allowsHitTesting(false)

                if interactive {
                    // Fallback tap layer for 24pt nearest-pad forgiveness around smaller joints/pads
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            if let pad = BodySilhouetteGeometry.hitTest(point: location, side: side, in: figureRect) {
                                onTapPad?(pad)
                            }
                        }

                    // Exact vector hit targets per pad (zero drag interference, crisp long-press & accessibility)
                    ForEach(pads) { pad in
                        let padPath = pad.path(in: figureRect)
                        let severity = selections[pad.regionId] ?? 0
                        BodyPadHitShape(path: padPath)
                            .fill(Color.clear)
                            .contentShape(BodyPadHitShape(path: padPath))
                            .onTapGesture {
                                onTapPad?(pad)
                            }
                            .onLongPressGesture(minimumDuration: 0.36, maximumDistance: 16) {
                                onLongPressPad?(pad)
                            }
                            .accessibilityLabel(pad.fullSidedDisplayName)
                            .accessibilityValue(severity == 2 ? "Sharp pain" : (severity == 1 ? "Sore or tight" : "Clear"))
                            .accessibilityAddTraits(severity > 0 ? [.isSelected] : [])
                            .accessibilityIdentifier("body_pad_\(pad.regionId)")
                    }
                }
            }
        }
    }

    private func drawRadialDotGrid(in context: inout GraphicsContext, size: CGSize) {
        let spacing: CGFloat = 11.0
        let cx = size.width * 0.5
        let cy = size.height * 0.48
        let maxR = max(1.0, hypot(size.width * 0.55, size.height * 0.52))

        let cols = Int(size.width / spacing)
        let rows = Int(size.height / spacing)
        let offsetX = (size.width - CGFloat(cols) * spacing) * 0.5
        let offsetY = (size.height - CGFloat(rows) * spacing) * 0.5

        for r in 0...rows {
            let y = offsetY + CGFloat(r) * spacing
            for c in 0...cols {
                let x = offsetX + CGFloat(c) * spacing
                let distNorm = hypot(x - cx, y - cy) / maxR
                let fade = max(0.0, 1.0 - pow(distNorm, 1.55))
                guard fade > 0.04 else { continue }
                let rect = CGRect(x: x - 0.7, y: y - 0.7, width: 1.4, height: 1.4)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .color(Color(hex: 0x262930).opacity(Double(fade) * 0.65))
                )
            }
        }
    }
}

private struct BodyPadHitShape: Shape {
    let path: Path

    func path(in rect: CGRect) -> Path {
        path
    }
}
