import derelict.glfw3.glfw3;
import derelict.opengl3.gl3;
import std.conv;
import std.string;
import std.stdio;
import std.file;
import std.algorithm : fill;

enum shaderType
{
	VERTEX_SHADER, FRAGMENT_SHADER, FINAL_SHADER
};

void checkCompileErrors(uint shader, uint type)
{
	int success = 1;
	char[1024] infoLog;
	fill(infoLog, '\0');
	switch(type)
	{
		case shaderType.FINAL_SHADER:
			glGetProgramiv(shader, GL_LINK_STATUS, &success);
			glGetProgramInfoLog(shader, 1024, cast(int*) null, cast(char*) infoLog);
			break;
		default:
			glGetShaderiv(shader, GL_COMPILE_STATUS, &success);
			glGetShaderInfoLog(shader, 1024, cast(int*) null, cast(char*) infoLog);
			break;
	}
	if(!success) writeln(infoLog);
}

uint CreateShader(string vertexShaderPath, string fragmentShaderPath)
{
	GLuint ID;
	const char* vertexShaderCode = readText(vertexShaderPath).toStringz();
	const char* fragmentShaderCode = readText(fragmentShaderPath).toStringz();
	
	uint vertexShader, fragmentShader;
	
	vertexShader = glCreateShader(GL_VERTEX_SHADER);
	glShaderSource(vertexShader, 1, &vertexShaderCode, null);
	glCompileShader(vertexShader);
	checkCompileErrors(vertexShader, shaderType.VERTEX_SHADER);

	fragmentShader = glCreateShader(GL_FRAGMENT_SHADER);
	glShaderSource(fragmentShader, 1, &fragmentShaderCode, null);
	glCompileShader(fragmentShader);
	checkCompileErrors(fragmentShader, shaderType.FRAGMENT_SHADER);

	ID = glCreateProgram();
	glAttachShader(ID, vertexShader);
	glAttachShader(ID, fragmentShader);
	glLinkProgram(ID);
	checkCompileErrors(ID, shaderType.FINAL_SHADER);

	glDeleteShader(vertexShader);
	glDeleteShader(fragmentShader);
	
	return ID;
}