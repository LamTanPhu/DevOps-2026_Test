function taskReducer(tasks, action) {
    switch (action.type) {
        // task = the saved task returned by the server (it has its real _id)
        case "ADD_TASK": {
            return [...tasks, action.task]
        }
        case "SET_TASK": {
            return action.payload
        }
        // task = the updated task returned by the server (PUT or PATCH)
        case "UPDATE_TASK": {
            return tasks.map((task) => task._id === action.task._id ? action.task : task)
        }
        case "REMOVE_TASK": {
            return tasks.filter((task) => task._id !== action._id)
        }
        default: {
            throw Error("Unknown Action" + action.type)
        }
    }
}

export default taskReducer;
