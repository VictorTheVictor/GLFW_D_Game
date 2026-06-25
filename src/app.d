import derelict.glfw3.glfw3;
import derelict.opengl3.gl3;
import derelict.assimp3.assimp;

import vertexFormat;
import shaderLoader;
import textureLoader;
import linearAlgebra;
//import callbacks;

import std.conv;
import std.string;
import std.format;
import std.math;
import std.stdio;
import std.datetime;
import std.random;

const GLuint WIDTH = 853, HEIGHT = 480;
const int ENTITY_COUNT = 150, LIGHT_COUNT = 10;

camera_t camera;

float deltaTime = 0.0f;
float lastFrame = 0.0f;

struct entity_t
{
	vec3 position;
	vec3 rotation;
}

struct light_t
{
	vec3 position;
	vec3 rotation;
	vec3 color = vec3(1.0f);
}

struct camera_t
{
	vec3 position   = vec3(0.0f, 0.0f,  3.0f);
	vec3 front = vec3(0.0f, 0.0f, -1.0f);
	vec3 up    = vec3(0.0f, 1.0f,  0.0f);

	float sensitivity = 0.10f;

	bool firstMouse = true;
	float yaw   = -90.0f;	// yaw is initialized to -90.0 degrees since a yaw of 0.0 results in a direction vector pointing to the right so we initially rotate a bit to the left.
	float pitch =  0.0f;
	float lastX =  0.0f;
	float lastY =  0.0f;
	float fov   =  60.0f;
}

void setMatrices(GLuint gameShader, vec3 position, vec3 rotation, float scaleFactor)
{
	mat4 projection = getProjectionMatrix(camera.fov, cast(float) WIDTH / cast(float) HEIGHT, 0.1f, 100.0f);
	uint projectionLoc = glGetUniformLocation(gameShader, "projection");
	glUniformMatrix4fv(projectionLoc, 1, GL_FALSE, cast(float*) projection.data);

	mat4 view = getViewMatrix(camera.position, camera.position + camera.front, camera.up);
	uint viewLoc  = glGetUniformLocation(gameShader, "view");
	glUniformMatrix4fv(viewLoc, 1, GL_FALSE, cast(float*) view.data);

	mat4 model;
	model.rotate(rotation.x, rotation.y, rotation.z);
	//if(entity_array[i].type != 1) model.rotate(glfwGetTime()*10.0f*(i-10));
	model.scale(scaleFactor);
	model.translate(position.x, position.y, position.z);
	uint modelLoc = glGetUniformLocation(gameShader, "model");
	glUniformMatrix4fv(modelLoc, 1, GL_FALSE, cast(float*) model.data);
}

void main()
{
	DerelictGL3.load();

	glfwInit();
	glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
	glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
	glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);
	glfwWindowHint(GLFW_RESIZABLE, GL_FALSE);
	GLFWwindow* window = glfwCreateWindow(WIDTH, HEIGHT, "LearnOpenGL", null, null);
	glfwMakeContextCurrent(window);
	glfwSetInputMode(window, GLFW_CURSOR, GLFW_CURSOR_HIDDEN);
	glfwSetFramebufferSizeCallback(window, &framebuffer_size_callback);
	glfwSetCursorPosCallback(window, &mouse_callback);
	glfwSetScrollCallback(window, &scroll_callback);

	DerelictGL3.reload();
	DerelictASSIMP3.load();
	//loadAssimp();

	Random rng = Random(Clock.currTime().second);
	entity_t[ENTITY_COUNT] entity_array;
	foreach(i; 0.. ENTITY_COUNT)
	{
		entity_array[i].position = vec3(uniform(-10.0f, 10.0f, rng), uniform(-10.0f, 10.0f, rng), uniform(-10.0f, 10.0f, rng));
		entity_array[i].rotation = vec3(uniform(0.0f, 360.0f, rng), uniform(0.0f, 360.0f, rng), uniform(0.0f, 360.0f, rng));
	}

	light_t[LIGHT_COUNT] light_array;
	foreach(i; 0.. LIGHT_COUNT)
	{
		light_array[i].position = vec3(uniform(-10.0f, 10.0f, rng), uniform(-10.0f, 10.0f, rng), uniform(-10.0f, 10.0f, rng));
		light_array[i].rotation = vec3(uniform(0.0f, 360.0f, rng), uniform(0.0f, 360.0f, rng), uniform(0.0f, 360.0f, rng));
	}

	int width, height;
	glfwGetFramebufferSize(window, &width, &height);
	glViewport(0, 0, width, height);

	glEnable(GL_DEPTH_TEST);
	GLuint mainShader = CreateShader("cubeVertexShader.glsl", "cubeFragmentShader.glsl");
	GLuint lightSourceShader = CreateShader("lightSourceVertexShader.glsl", "lightSourceFragmentShader.glsl");

	GLuint cubeVAO, lightVAO, VBO, EBO;
	initVertexObject(&cubeVAO, &lightVAO, &VBO, &EBO);

	GLuint diffuseMap, specularMap;
	CreateTexture("container2.bmp", &diffuseMap);
	CreateTexture("container2_specular.bmp", &specularMap);

	glUseProgram(mainShader);
	glUniform1i(glGetUniformLocation(mainShader, "material.diffuse"), 0);
	glUniform1i(glGetUniformLocation(mainShader, "material.specular"), 1);

	while(!glfwWindowShouldClose(window))
	{
		float currentFrame = cast(float)glfwGetTime();
		deltaTime = currentFrame - lastFrame;
		lastFrame = currentFrame;

		processInput(window);

		glClearColor(0.2f, 0.3f, 0.3f, 1.0f);
		glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
		//writeln(cast(char*) format("pointLights[%d].position", 5));
		//entity_array[1].position = vec3(0.0f, sin(glfwGetTime()/2.0f)*10.0f, 0.0f);
		foreach(i; 0 .. ENTITY_COUNT)
		{
			glUseProgram(mainShader);
			glBindVertexArray(cubeVAO);

			glActiveTexture(GL_TEXTURE0);
			glBindTexture(GL_TEXTURE_2D, diffuseMap);

			glActiveTexture(GL_TEXTURE1);
			glBindTexture(GL_TEXTURE_2D, specularMap);

			glUniform3f(glGetUniformLocation(mainShader, "viewPos"), camera.position.x, camera.position.y, camera.position.z);
			glUniform1f(glGetUniformLocation(mainShader, "material.shininess"), 32.0f);

			glUniform3f(glGetUniformLocation(mainShader, "dirLight.direction"), -0.2f, -1.0f, -0.3f);
			glUniform3f(glGetUniformLocation(mainShader, "dirLight.ambient"), 0.05f, 0.05f, 0.05f);
			glUniform3f(glGetUniformLocation(mainShader, "dirLight.diffuse"), 0.5f, 0.5f, 0.5f);
			glUniform3f(glGetUniformLocation(mainShader, "dirLight.specular"), 0.5f, 0.5f, 0.5f);

			foreach(j; 0 .. LIGHT_COUNT)
			{
			    string positionLocation = format("pointLights[%d].position", j);
			    string ambientLocation = format("pointLights[%d].ambient", j);
			    string diffuseLocation = format("pointLights[%d].diffuse", j);
			    string specularLocation = format("pointLights[%d].specular", j);
			    string constantLocation = format("pointLights[%d].constant", j);
			    string linearLocation = format("pointLights[%d].linear", j);
			    string quadraticLocation = format("pointLights[%d].quadratic", j);

			    glUniform3f(glGetUniformLocation(mainShader, positionLocation.toStringz), light_array[j].position.x, light_array[j].position.y, light_array[j].position.z);
			    glUniform3f(glGetUniformLocation(mainShader, ambientLocation.toStringz), 0.05f, 0.05f, 0.05f);
			    glUniform3f(glGetUniformLocation(mainShader, diffuseLocation.toStringz), 0.5f, 0.5f, 0.5f);
			    glUniform3f(glGetUniformLocation(mainShader, specularLocation.toStringz), 1.0f, 1.0f, 1.0f);
			    glUniform1f(glGetUniformLocation(mainShader, constantLocation.toStringz), 1.0f);
			    glUniform1f(glGetUniformLocation(mainShader, linearLocation.toStringz), 0.09f);
			    glUniform1f(glGetUniformLocation(mainShader, quadraticLocation.toStringz), 0.032f);
			}


			glUniform3f(glGetUniformLocation(mainShader, "spotLight.position"), camera.position.x, camera.position.y, camera.position.z);
			glUniform3f(glGetUniformLocation(mainShader, "spotLight.direction"), camera.front.x, camera.front.y, camera.front.z);
			glUniform3f(glGetUniformLocation(mainShader, "spotLight.ambient"), 0.0f, 0.0f, 0.0f);
			glUniform3f(glGetUniformLocation(mainShader, "spotLight.diffuse"), 1.0f, 1.0f, 1.0f);
			glUniform3f(glGetUniformLocation(mainShader, "spotLight.specular"), 1.0f, 1.0f, 1.0f);
			glUniform1f(glGetUniformLocation(mainShader, "spotLight.cutOff"), cos(toRadians(12.5f)));
			glUniform1f(glGetUniformLocation(mainShader, "spotLight.outerCutOff"), cos(toRadians(17.5f)));
			glUniform1f(glGetUniformLocation(mainShader, "spotLight.constant"), 1.0f);
			glUniform1f(glGetUniformLocation(mainShader, "spotLight.linear"), 0.09f);
			glUniform1f(glGetUniformLocation(mainShader, "spotLight.quadratic"), 0.032f);

			setMatrices(mainShader, entity_array[i].position, entity_array[i].rotation, 0.5f);

			glDrawArrays(GL_TRIANGLES, 0, 36);
		}

		foreach(i; 0 .. LIGHT_COUNT)
		{
			glUseProgram(lightSourceShader);
			glBindVertexArray(lightVAO);
			glUniform3f(glGetUniformLocation(lightSourceShader, "lightColor"), light_array[i].color.x, light_array[i].color.y, light_array[i].color.z);
			setMatrices(lightSourceShader, light_array[i].position, light_array[i].rotation, 0.25f);
			glDrawArrays(GL_TRIANGLES, 0, 36);
		}

		glfwSwapBuffers(window);
		glfwPollEvents();
	}

	glDeleteVertexArrays(1, &cubeVAO);
	glDeleteVertexArrays(1, &lightVAO);
	glDeleteBuffers(1, &VBO);
	//glDeleteBuffers(1, &EBO);
	glDeleteProgram(mainShader);
	glDeleteProgram(lightSourceShader);
	glfwTerminate();
}

void processInput(GLFWwindow *window)
{
	float cameraSpeed = 0.05f+0.05f*glfwGetKey(window, GLFW_KEY_LCTRL);

	if (glfwGetKey(window, GLFW_KEY_ESCAPE) == GLFW_PRESS)
		glfwSetWindowShouldClose(window, true);
	if (glfwGetKey(window, GLFW_KEY_W) == GLFW_PRESS)
		camera.position += (((camera.front ~ camera.up) ~ camera.up).normalize * -cameraSpeed);
	if (glfwGetKey(window, GLFW_KEY_S) == GLFW_PRESS)
		camera.position += (((camera.front ~ camera.up) ~ camera.up).normalize * cameraSpeed);
	if (glfwGetKey(window, GLFW_KEY_A) == GLFW_PRESS)
		camera.position += ((camera.front ~ camera.up).normalize * -cameraSpeed);
	if (glfwGetKey(window, GLFW_KEY_D) == GLFW_PRESS)
		camera.position += ((camera.front ~ camera.up).normalize * cameraSpeed);
	if (glfwGetKey(window, GLFW_KEY_SPACE) == GLFW_PRESS)
		camera.position += camera.up * cameraSpeed;
	if (glfwGetKey(window, GLFW_KEY_LSHIFT) == GLFW_PRESS)
		camera.position += camera.up * -cameraSpeed;
}

extern (C) void framebuffer_size_callback(GLFWwindow* window, int width, int height) nothrow
{
	// make sure the viewport matches the new window dimensions; note that width and
	// height will be significantly larger than specified on retina displays.
	glViewport(0, 0, width, height);
}

extern (C) void mouse_callback(GLFWwindow* window, double _x, double _y) nothrow
{
	float xOffset = (_x - WIDTH/2) * camera.sensitivity;
	float yOffset = (HEIGHT/2- _y) * camera.sensitivity;

	camera.lastX = _x;
	camera.lastY = _y;

	camera.yaw += xOffset;
	camera.pitch += yOffset;

	if (camera.pitch > 89.0f)
		camera.pitch = 89.0f;
	if (camera.pitch < -89.0f)
		camera.pitch = -89.0f;

	vec3 front;
	front.data[0] = cos(toRadians(camera.yaw)) * cos(toRadians(camera.pitch));
	front.data[1] = sin(toRadians(camera.pitch));
	front.data[2] = sin(toRadians(camera.yaw)) * cos(toRadians(camera.pitch));

	front = front.normalize();
	camera.front = front;
	glfwSetCursorPos(window, WIDTH/2, HEIGHT/2);
}

extern (C) void scroll_callback(GLFWwindow* window, double xoffset, double yoffset) nothrow
{
	camera.fov -= cast(float)yoffset;
	if (camera.fov < 1.0f)
		camera.fov = 1.0f;
	if (camera.fov > 90.0f)
		camera.fov = 90.0f;
}
