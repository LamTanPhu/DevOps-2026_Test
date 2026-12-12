import express from "express"
import { addTask, getTask, updateTask, patchTask, deleteTask } from "../controllers/taskController.js"
import requireAuth from "../middleware/requireAuth.js";
const router = express.Router();

router.post("/addTask", requireAuth, addTask)       // create
router.get("/getTask", requireAuth, getTask)        // read (list)
router.put("/:id", requireAuth, updateTask)         // replace
router.patch("/:id", requireAuth, patchTask)        // partial update
router.delete("/:id", requireAuth, deleteTask)      // delete

export default router;
