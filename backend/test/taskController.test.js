import { test, mock, afterEach } from "node:test";
import assert from "node:assert/strict";
import taskModel from "../models/taskModel.js";
import { updateTask, patchTask, deleteTask } from "../controllers/taskController.js";

const ID = "507f1f77bcf86cd799439011";   // a valid Mongo ObjectId
const USER = "user-123";

const makeRes = () => {
    const res = { statusCode: 200, body: null };
    res.status = (code) => { res.statusCode = code; return res; };
    res.json = (body) => { res.body = body; return res; };
    return res;
};
const makeReq = (body = {}, id = ID) => ({ params: { id }, body, user: { id: USER } });

afterEach(() => mock.restoreAll());

// ---------- PUT ----------
test("PUT rejects an invalid task id", async () => {
    const res = makeRes();
    await updateTask(makeReq({ title: "a", description: "b" }, "not-an-id"), res);
    assert.equal(res.statusCode, 400);
});

test("PUT rejects a missing title", async () => {
    const res = makeRes();
    await updateTask(makeReq({ description: "b" }), res);
    assert.equal(res.statusCode, 400);
});

test("PUT updates the task and only looks in the caller's own tasks", async () => {
    const saved = { _id: ID, title: "New", description: "Desc", completed: false, userId: USER };
    const stub = mock.method(taskModel, "findOneAndUpdate", async () => saved);
    const res = makeRes();
    await updateTask(makeReq({ title: "New", description: "Desc" }), res);
    assert.equal(res.statusCode, 200);
    assert.deepEqual(res.body.task, saved);
    const [filter, update] = stub.mock.calls[0].arguments;
    assert.deepEqual(filter, { _id: ID, userId: USER });
    assert.deepEqual(update, { title: "New", description: "Desc", completed: false });
});

test("PUT returns 404 when the task does not exist or belongs to someone else", async () => {
    mock.method(taskModel, "findOneAndUpdate", async () => null);
    const res = makeRes();
    await updateTask(makeReq({ title: "a", description: "b" }), res);
    assert.equal(res.statusCode, 404);
});

// ---------- PATCH ----------
test("PATCH changes only the fields that were sent", async () => {
    const stub = mock.method(taskModel, "findOneAndUpdate", async () => ({ _id: ID, completed: true }));
    const res = makeRes();
    await patchTask(makeReq({ completed: true }), res);
    assert.equal(res.statusCode, 200);
    const [filter, update] = stub.mock.calls[0].arguments;
    assert.deepEqual(filter, { _id: ID, userId: USER });
    assert.deepEqual(update, { completed: true });
});

test("PATCH rejects an empty body", async () => {
    const res = makeRes();
    await patchTask(makeReq({}), res);
    assert.equal(res.statusCode, 400);
});

test("PATCH rejects a non-boolean completed value", async () => {
    const res = makeRes();
    await patchTask(makeReq({ completed: "yes" }), res);
    assert.equal(res.statusCode, 400);
});

test("PATCH returns 404 for a task that is not found", async () => {
    mock.method(taskModel, "findOneAndUpdate", async () => null);
    const res = makeRes();
    await patchTask(makeReq({ title: "x" }), res);
    assert.equal(res.statusCode, 404);
});

// ---------- DELETE ----------
test("DELETE removes the caller's task", async () => {
    const stub = mock.method(taskModel, "findOneAndDelete", async () => ({ _id: ID }));
    const res = makeRes();
    await deleteTask(makeReq(), res);
    assert.equal(res.statusCode, 200);
    assert.deepEqual(stub.mock.calls[0].arguments[0], { _id: ID, userId: USER });
});

test("DELETE returns 404 when nothing was deleted", async () => {
    mock.method(taskModel, "findOneAndDelete", async () => null);
    const res = makeRes();
    await deleteTask(makeReq(), res);
    assert.equal(res.statusCode, 404);
});

test("DELETE rejects an invalid task id", async () => {
    const res = makeRes();
    await deleteTask(makeReq({}, "123"), res);
    assert.equal(res.statusCode, 400);
});
