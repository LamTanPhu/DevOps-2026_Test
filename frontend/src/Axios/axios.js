import axios from "axios"

// "/api" works behind nginx (Docker / VPS).
// For plain local dev (npm start), set REACT_APP_API_URL=http://localhost:8000/api
const instance = axios.create({
    baseURL: process.env.REACT_APP_API_URL || "/api"
})

export default instance
