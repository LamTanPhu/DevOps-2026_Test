import React, { useContext, useState } from 'react';
import moment from 'moment';
import "./task.css";
import TaskContext from '../../context/TaskContext';
import TokenContext from '../../context/TokenContext';
import axios from '../../Axios/axios.js';
import DeleteIcon from '@mui/icons-material/Delete';
import EditIcon from '@mui/icons-material/Edit';
import CheckIcon from '@mui/icons-material/Check';
import CloseIcon from '@mui/icons-material/Close';

function Task({ task }) {
    const { dispatch } = useContext(TaskContext);
    const { userToken } = useContext(TokenContext);
    const [editing, setEditing] = useState(false);
    const [title, setTitle] = useState(task.title);
    const [description, setDescription] = useState(task.description);
    const [error, setError] = useState("");

    const config = { headers: { Authorization: `Bearer ${userToken}` } };
    const showError = (err, fallback) => setError(err?.response?.data?.message || fallback);

    // DELETE /api/task/:id
    const handleRemove = async (e) => {
        e.preventDefault();
        try {
            await axios.delete(`/task/${task._id}`, config);
            dispatch({ type: "REMOVE_TASK", _id: task._id });
        } catch (err) {
            showError(err, "Could not delete the task");
        }
    }

    // PATCH /api/task/:id  (only the completed flag changes)
    const handleMarkDone = async () => {
        try {
            const res = await axios.patch(`/task/${task._id}`, { completed: !task.completed }, config);
            dispatch({ type: "UPDATE_TASK", task: res.data.task });
            setError("");
        } catch (err) {
            showError(err, "Could not update the task");
        }
    }

    // PUT /api/task/:id  (replace title + description)
    const handleSave = async (e) => {
        e.preventDefault();
        try {
            const res = await axios.put(
                `/task/${task._id}`,
                { title, description, completed: task.completed },
                config
            );
            dispatch({ type: "UPDATE_TASK", task: res.data.task });
            setEditing(false);
            setError("");
        } catch (err) {
            showError(err, "Could not save the task");
        }
    }

    const handleCancel = () => {
        setTitle(task.title);
        setDescription(task.description);
        setEditing(false);
        setError("");
    }

    return (
        <div className='bg-slate-300 py-4 rounded-lg shadow-md flex items-center justify-center gap-2 mb-3'>
            <div className="mark-done">
                <input type="checkbox" className="checkbox" onChange={handleMarkDone} checked={task.completed} />
            </div>
            <div className="task-info text-slate-900 text-sm w-10/12">
                {editing ? (
                    <form onSubmit={handleSave}>
                        <input
                            type="text"
                            value={title}
                            required
                            onChange={(e) => setTitle(e.target.value)}
                            className='block w-full p-1 mb-2 rounded border border-gray-400' />
                        <textarea
                            rows={3}
                            value={description}
                            required
                            onChange={(e) => setDescription(e.target.value)}
                            style={{ resize: "none" }}
                            className='block w-full p-1 mb-2 rounded border border-gray-400' />
                        <div className='flex gap-2'>
                            <button type="submit" className='bg-blue-700 text-white rounded px-3 py-1 flex items-center'>
                                <CheckIcon style={{ fontSize: 18 }} /> Save
                            </button>
                            <button type="button" onClick={handleCancel} className='bg-gray-500 text-white rounded px-3 py-1 flex items-center'>
                                <CloseIcon style={{ fontSize: 18 }} /> Cancel
                            </button>
                        </div>
                    </form>
                ) : (
                    <>
                        <h4 className="task-title text-lg capitalize">{task.title}</h4>
                        <p className="task-description">{task.description}</p>
                    </>
                )}
                {error && <p className='text-red-700 mt-1'>{error}</p>}
                <div className=' italic opacity-60'>
                    {
                        task?.createdAt ? (
                            <p>{moment(task.createdAt).fromNow()}</p>
                        ) : (
                            <p>just now</p>
                        )
                    }
                </div>
            </div>
            <div className="remove-task text-sm text-white flex flex-col gap-2">
                <EditIcon
                    style={{ fontSize: 30, cursor: "pointer" }}
                    size="large"
                    onClick={() => setEditing(true)}
                    className="edit-task-btn bg-blue-700 rounded-full border-2 shadow-2xl border-white p-1" />
                <DeleteIcon
                    style={{ fontSize: 30, cursor: "pointer" }}
                    size="large"
                    onClick={handleRemove}
                    className="remove-task-btn bg-blue-700 rounded-full border-2 shadow-2xl border-white p-1" />
            </div>
        </div>
    );
}

export default Task;
