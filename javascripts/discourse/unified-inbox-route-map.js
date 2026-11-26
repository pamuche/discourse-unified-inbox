export default {
  resource: "user.userPrivateMessages",
  map() {
    this.route("unified", { path: "/unified" });
  },
};
