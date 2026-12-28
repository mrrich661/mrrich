 import Foundation import Observation enum AppTab: Int, CaseIterable { /// Redesign tab bar: Feed, History, Schedule, Votes, Tax $.

/// Laws, Search, Saved and Settings stay reachable from the Feed toolbar menu.

case feed, history, schedule, votes, tax

}

@Observable

class AppRouter {

var selectedTab: AppTab = .feed

}

