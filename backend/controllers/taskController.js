import mongoose from "mongoose";
import { createTransport } from 'nodemailer';
import dotenv from "dotenv";
import taskModel from "../models/taskModel.js";
import userModel from "../models/userModel.js";
dotenv.config();

const sendMail = (email, subject, title, description) => {
    var transporter = createTransport({
        service: 'gmail',
        auth: {
            user: process.env.GMAIL_USERNAME,
            pass: process.env.GMAIL_PASSWORD
        }
    });

    var mailOptions = {
        from: process.env.GMAIL_USERNAME,
        to: email,
        subject: subject,
        html: `<h1>Task added successfully</h1><h2>Title: ${title}</h2><h3>Description: ${description}</h3>`
    };

    transporter.sendMail(mailOptions, function (error, info) {
        if (error) {
            console.log(error);
        } else {
            console.log('Email sent: ' + info.response);
        }
    });
}

const isValidId = (id) => mongoose.Types.ObjectId.isValid(id);
const isNonEmptyString = (value) => typeof value === "string" && value.trim() !== "";

// POST /api/task/addTask  -> create a task
const addTask = async (req, res) => {
    const { title, description } = req.body;
    const userId = req.user.id;
    if (!isNonEmptyString(title) || !isNonEmptyString(description)) {
        return res.status(400).json({ message: "Title and description are required" });
    }
    try {
        const task = await taskModel.create({ title, description, completed: false, userId });
        // Email is optional: only sent when Gmail credentials are configured
        if (process.env.GMAIL_USERNAME && process.env.GMAIL_PASSWORD) {
            const user = await userModel.findById(userId);
            if (user) sendMail(user.email, "Task Added", title, description);
        }
        return res.status(201).json({ message: "Task added successfully", task });
    } catch (error) {
        return res.status(500).json({ message: error.message });
    }
}

// GET /api/task/getTask  -> list the logged-in user's tasks
const getTask = (req, res) => {
    taskModel.find({ userId: req.user.id })
        .then((data) => res.status(200).json(data))
        .catch((error) => res.status(500).json({ message: error.message }))
}

// PUT /api/task/:id  -> replace a task (title + description required, completed defaults to false)
const updateTask = async (req, res) => {
    const { id } = req.params;
    const { title, description, completed } = req.body;
    if (!isValidId(id)) {
        return res.status(400).json({ message: "Invalid task id" });
    }
    if (!isNonEmptyString(title) || !isNonEmptyString(description)) {
        return res.status(400).json({ message: "Title and description are required" });
    }
    if (completed !== undefined && typeof completed !== "boolean") {
        return res.status(400).json({ message: "completed must be true or false" });
    }
    try {
        const task = await taskModel.findOneAndUpdate(
            { _id: id, userId: req.user.id },   // only the owner can change it
            { title, description, completed: completed === true },
            { new: true, runValidators: true }
        );
        if (!task) {
            return res.status(404).json({ message: "Task not found" });
        }
        return res.status(200).json({ message: "Task updated successfully", task });
    } catch (error) {
        return res.status(500).json({ message: error.message });
    }
}

// PATCH /api/task/:id  -> change only the fields you send (title, description, completed)
const patchTask = async (req, res) => {
    const { id } = req.params;
    if (!isValidId(id)) {
        return res.status(400).json({ message: "Invalid task id" });
    }
    const updates = {};
    for (const field of ["title", "description"]) {
        if (req.body[field] !== undefined) {
            if (!isNonEmptyString(req.body[field])) {
                return res.status(400).json({ message: `${field} must be a non-empty string` });
            }
            updates[field] = req.body[field];
        }
    }
    if (req.body.completed !== undefined) {
        if (typeof req.body.completed !== "boolean") {
            return res.status(400).json({ message: "completed must be true or false" });
        }
        updates.completed = req.body.completed;
    }
    if (Object.keys(updates).length === 0) {
        return res.status(400).json({ message: "Send at least one of: title, description, completed" });
    }
    try {
        const task = await taskModel.findOneAndUpdate(
            { _id: id, userId: req.user.id },
            updates,
            { new: true, runValidators: true }
        );
        if (!task) {
            return res.status(404).json({ message: "Task not found" });
        }
        return res.status(200).json({ message: "Task updated successfully", task });
    } catch (error) {
        return res.status(500).json({ message: error.message });
    }
}

// DELETE /api/task/:id  -> delete a task
const deleteTask = async (req, res) => {
    const { id } = req.params;
    if (!isValidId(id)) {
        return res.status(400).json({ message: "Invalid task id" });
    }
    try {
        const task = await taskModel.findOneAndDelete({ _id: id, userId: req.user.id });
        if (!task) {
            return res.status(404).json({ message: "Task not found" });
        }
        return res.status(200).json({ message: "Task deleted successfully", id });
    } catch (error) {
        return res.status(500).json({ message: error.message });
    }
}

export { addTask, getTask, updateTask, patchTask, deleteTask }
