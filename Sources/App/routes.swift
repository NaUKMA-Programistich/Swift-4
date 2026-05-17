import Vapor

// Пристрій підтримує команди повороту (left, right) на кут кратний 90 градусам (в межах 0...359) і руху вперед forward на певну відстань в метрах.
// При рядковому відображенні команд, кут повороту відбражати стрілочкою з юнікоду (←, ↑, →, ↓) рахуючи від 0, а рух вперед стрілочкою з відстанню в дужках (наприклад ↑(12m)). Відстань показувати в cm, dm, m залежно від фактичної відстані за правилом: якщо відстань менше 1м — показувати в дм, якщо менше одного дм — показувати в см.
// Підказка: команда, кут, відстань та координата виглядають як самостійні типи.

struct Coordinate {
    let x: Int
    let y: Int
}

struct Destination {
    let value: Int
    
    init(value: Double) {
        self.value = Int(value * 100)
    }
    
    init(value: Int) {
        self.value = value
    }
    
    func toString() -> String {
        let strValue = Double(value)
        switch value {
        case _ where value >= 100:
            return "↑(\(strValue / 100.0))m"
        case _ where value >= 10:
            return "↑(\(strValue / 10.0))dm"
        default:
            return "↑(\(strValue))sm"
        }
    }
    
    func toStringWithoutArrow() -> String {
        let strValue = Double(value)
        switch value {
        case _ where value >= 100:
            return "\(strValue / 100.0)m"
        case _ where value >= 10:
            return "\(strValue / 10.0)dm"
        default:
            return "\(strValue)sm"
        }
    }
}

enum Command {
    case angle(Angle)
    case forward(Destination)
    
    func toString() -> String {
        switch self {
        case .angle(let angle):
            return angle.rawValue
        case .forward(let dist):
            return dist.toString()
        }
    }
}

enum Angle: String {
    case left = "←"
    case right = "→"
    case top = "↑"
    case bottom = "↓"
    
    init?(action: String, value: Int) {
        switch action {
        case "right":
            switch value {
            case 0: self = Angle.top
            case 90: self = Angle.right
            case 180: self = Angle.bottom
            case 270: self = Angle.left
            default: return nil
            }
        case "left":
            switch value {
            case 0: self = Angle.top
            case 90: self = Angle.left
            case 180: self = Angle.bottom
            case 270: self = Angle.right
            default: return nil
            }
        default: return nil
        }
    }
}


class RobotCommandProcessor {
    var commands: [Command] = [] {
        didSet {
            var currentAngle = Angle.top
            var currentCoordinate = Coordinate(x: 0, y: 0)
            var currentDistance: Int = 0
            self.commands.forEach { command in
                var distance: Int = 0
                var newAngle: Optional<Angle> = nil
                switch command {
                case .angle(let value):
                    switch value {
                    case .top:
                        switch currentAngle {
                        case .left: newAngle = Angle.left
                        case .bottom: newAngle = Angle.bottom
                        case .top: newAngle = Angle.top
                        case .right: newAngle = Angle.right
                        }
                    case .bottom:
                        switch currentAngle {
                        case .left: newAngle = Angle.right
                        case .bottom: newAngle = Angle.top
                        case .top: newAngle = Angle.bottom
                        case .right: newAngle = Angle.left
                        }
                    case .left:
                        switch currentAngle {
                        case .left: newAngle = Angle.bottom
                        case .bottom: newAngle = Angle.right
                        case .top: newAngle = Angle.left
                        case .right: newAngle = Angle.top
                        }
                    case .right:
                        switch currentAngle {
                        case .left: newAngle = Angle.top
                        case .bottom: newAngle = Angle.left
                        case .top: newAngle = Angle.right
                        case .right: newAngle = Angle.bottom
                        }
                    }
                case .forward(let dist): distance += dist.value
                }
                if let newAngleNoNull = newAngle {
                    currentAngle = newAngleNoNull

                }
                else {
                    currentDistance += distance
                    switch currentAngle {
                    case .top:
                        let x = currentCoordinate.x
                        let y = distance + currentCoordinate.y
                        currentCoordinate = Coordinate(x: x, y: y)
                    case .bottom:
                        let x = currentCoordinate.x
                        let y = distance - currentCoordinate.y
                        currentCoordinate = Coordinate(x: x, y: y)
                    case .left:
                        let x = distance - currentCoordinate.x
                        let y = currentCoordinate.y
                        currentCoordinate = Coordinate(x: x, y: y)
                    case .right:
                        let x = distance + currentCoordinate.x
                        let y = currentCoordinate.y
                        currentCoordinate = Coordinate(x: x, y: y)
                   }
                }
            }
            self.currentCoordinate = currentCoordinate
            self.currentAngle = currentAngle
            self.currentDistance = Destination(value: currentDistance)
        }
        
    }
    var logs: [String] = []
    var currentAngle: Angle = Angle.top
    var currentDistance: Destination = Destination(value: 0.0)
    var currentCoordinate: Coordinate = Coordinate(x: 0, y: 0)
    
    func getAllCommands() -> [String] {
        return commands.map { $0.toString() }
    }
    
    func getLogs() -> [String] {
        return logs
    }
    
    func addCommand(command: String, index: Int) -> Bool {
        let commandParts = command.split(separator: " ")
        guard commandParts.count == 2 else {
            logs.append("ERROR: Command parts has not size 2. Data \(command) \(index)")
            return false
        }
        
        let commandAction = commandParts[0]
        let commandValue = commandParts[1]
        
        switch commandAction {
        case "forward":
            guard let value = Double(commandValue) else {
                logs.append("ERROR: Parse forward command value to double. Data \(commandValue)")
                return false
            }
            let destination = Destination.init(value: value)
            return addCommandByIndex(command: Command.forward(destination), index: index)
        default:
            guard let value = Int(commandValue) else {
                logs.append("ERROR: Parse else command value to int. Data \(commandValue)")
                return false
            }
            guard let angle = Angle.init(action: String(commandAction), value: value) else {
                logs.append("ERROR: Parse angle command value to int. Data \(commandAction) \(value)")
                return false
            }
            return addCommandByIndex(command: Command.angle(angle), index: index)
        }
    }
    
    func addCommandByIndex(command: Command, index: Int) -> Bool {
        if index == -1 {
            logs.append("INFO: Command \(command) add to end by index -1")
            commands.append(command)
            return true
        }
        let currentIndex = commands.count - 1
        if index == currentIndex + 1{
            logs.append("INFO: Command \(command) add to end by index \(index)")
            commands.append(command)
            return true
        }
        if index > currentIndex + 1 {
            logs.append("ERROR: Cannot post by \(index) because current index \(currentIndex)")
            return false
        }
        
        // +1 element
        commands.append(command)
        for i in index...currentIndex {
            commands[i+1] = commands[i]
        }
        commands[index] = command
        logs.append("INFO: Command \(command) add by index \(index)")
        return true
    }
    
    func deleteCommand(index: Int) -> Bool {
        if index < 0 {
            logs.append("ERROR: Delete command by \(index)")
            return false

        }
        let currentIndex = commands.count - 1
        if index > currentIndex {
            logs.append("ERROR: Delete command by \(index) because max index \(currentIndex)")
            return false
        }
        
        for i in index...currentIndex - 1 {
            commands[i] = commands[i+1]
        }
        commands.removeLast()
        logs.append("INFO: Delete command by \(index)")
        return true
    }
}



func routes(_ app: Application) throws {
    let robotCommandProcessor = RobotCommandProcessor()

    // 1
    app.get("commands") { req -> [String] in
        return robotCommandProcessor.getAllCommands()
    }

    // 2.1 Команди, що будуть приходити на вхід будуть в рядковому представленні у форматі <command_name> <number>. Наприклад right 90, forward 1.5
    app.post("command") { req -> Int in
        let command = try req.content.get(String.self, at: "command")
        let index = try req.content.get(Int.self, at: "index")
        if robotCommandProcessor.addCommand(command: command, index: index) {
            return 200
        }
        return 400
    }

    // 2.2
    app.delete("command") { req -> Int in
        let index = try req.content.get(Int.self, at: "index")
        if robotCommandProcessor.deleteCommand(index: index) {
            return 200
        }
        return 400
    }

    // 3
    app.get("final_position_angle") { req -> String in
        return robotCommandProcessor.currentAngle.rawValue
    }

    // 4
    app.get("total_route_length") { req -> String in
        return robotCommandProcessor.currentDistance.toStringWithoutArrow()
    }

    // 5
    app.get("final_coord") { req -> [Int] in
        let coordinate = robotCommandProcessor.currentCoordinate
        return [coordinate.x, coordinate.y]
    }

    // 6
    app.get("test_program_log") { req -> [String] in
        var testLogs: [String] = []
        
        let result1 = robotCommandProcessor.addCommand(command: "forward 0.03", index: -1)
        let distance1 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate1 = robotCommandProcessor.currentCoordinate
        let angle1 = robotCommandProcessor.currentAngle
        testLogs.append("Add Command - forward 0.03 index -1; Result - \(result1); Distance - \(distance1) Coordinate - \(coordinate1) Angle - \(angle1)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result2 = robotCommandProcessor.addCommand(command: "right 90", index: 1)
        let distance2 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate2 = robotCommandProcessor.currentCoordinate
        let angle2 = robotCommandProcessor.currentAngle
        testLogs.append("Add Command - right 90 index 1; Result - \(result2); Distance - \(distance2) Coordinate - \(coordinate2) Angle - \(angle2)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result3 = robotCommandProcessor.addCommand(command: "forward 1.5", index: 3)
        testLogs.append("Add Command - forward 1.5 index 3; Result - \(result3); Error because index more count - current index 1")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result4 = robotCommandProcessor.deleteCommand(index: 5)
        let distance4 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate4 = robotCommandProcessor.currentCoordinate
        let angle4 = robotCommandProcessor.currentAngle
        testLogs.append("Delete Command - 5; Result - \(result4); ; Error because index more count - current index 1")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result5 = robotCommandProcessor.addCommand(command: "forward 1.5", index: -1)
        let distance5 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate5 = robotCommandProcessor.currentCoordinate
        let angle5 = robotCommandProcessor.currentAngle
        testLogs.append("Add Command - forward 1.5 index -1; Result - \(result5); Distance - \(distance5) Coordinate - \(coordinate5) Angle - \(angle5)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result6 = robotCommandProcessor.deleteCommand(index: 1)
        let distance6 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate6 = robotCommandProcessor.currentCoordinate
        let angle6 = robotCommandProcessor.currentAngle
        testLogs.append("Delete Command - 1; Result - \(result6); Distance - \(distance6) Coordinate - \(coordinate6) Angle - \(angle6)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result7 = robotCommandProcessor.addCommand(command: "left 270", index: -1)
        let distance7 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate7 = robotCommandProcessor.currentCoordinate
        let angle7 = robotCommandProcessor.currentAngle
        testLogs.append("Add Command - left 270 index -1; Result - \(result7); Distance - \(distance7) Coordinate - \(coordinate7) Angle - \(angle7)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result8 = robotCommandProcessor.addCommand(command: "forward 0.6", index: 3)
        let distance8 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate8 = robotCommandProcessor.currentCoordinate
        let angle8 = robotCommandProcessor.currentAngle
        testLogs.append("Add Command - forward 0.6 index 3; Result - \(result8); Distance - \(distance8) Coordinate - \(coordinate8) Angle - \(angle8)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        let result9 = robotCommandProcessor.addCommand(command: "left 180", index: -1)
        let distance9 = robotCommandProcessor.currentDistance.toStringWithoutArrow()
        let coordinate9 = robotCommandProcessor.currentCoordinate
        let angle9 = robotCommandProcessor.currentAngle
        testLogs.append("Add Command - left 180; Result - \(result9); Distance - \(distance9) Coordinate - \(coordinate9) Angle - \(angle9)")
        testLogs.append("All Command - \(robotCommandProcessor.getAllCommands())")
        
        return testLogs
    }
}
